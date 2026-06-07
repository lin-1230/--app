import Foundation
@preconcurrency import Speech
@preconcurrency import AVFoundation

/// iOS Speech Framework-based speech recognition service
@Observable
final class SpeechRecognizerService: @unchecked Sendable, SpeechService {
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))
    private let audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?

    private(set) var isRecording = false
    private(set) var isPaused = false
    private(set) var currentTranscript = ""

    // Authorization status
    private(set) var isAuthorized = false

    // Error handling
    private(set) var errorMessage: String?

    // Continuation to bridge the async callback into async/await
    private var finalContinuation: CheckedContinuation<Void, Never>?

    // MARK: - Configuration

    /// When true, uses on-device recognition for privacy (no network needed).
    /// When false, uses Apple's server-based recognition for higher accuracy.
    /// Server recognition requires an active internet connection.
    var prefersOnDeviceRecognition: Bool = false

    /// Dream-related contextual vocabulary to improve recognition accuracy.
    /// These words are given higher priority by the speech recognizer.
    private static let dreamContextualVocabulary: [String] = [
        // Common dream scenarios
        "梦境", "醒来", "睡觉", "睡着", "迷迷糊糊",
        // Dream themes
        "飞翔", "坠落", "追逐", "逃跑", "迷路",
        "考试", "迟到", "裸体", "掉牙", "死亡",
        "重生", "变形", "穿越", "瞬间移动", "时空",
        // Common dream locations
        "家里", "学校", "办公室", "海边", "森林",
        "山顶", "地下室", "走廊", "电梯", "楼梯",
        "迷宫", "城堡", "废墟", "异世界", "天堂",
        "地狱", "宇宙", "海底", "云层", "镜中",
        // Common dream characters
        "陌生人", "家人", "朋友", "同事", "前男友",
        "前女友", "老师", "医生", "警察", "怪物",
        "鬼", "灵魂", "巨人", "动物", "婴儿",
        // Common dream emotions
        "恐惧", "焦虑", "紧张", "快乐", "悲伤",
        "愤怒", "惊讶", "迷茫", "安心", "幸福",
        "孤独", "困惑", "兴奋", "害怕", "轻松",
        // Common dream objects/actions
        "手机", "门", "钥匙", "车", "水",
        "火", "镜子", "窗户", "灯", "暗",
        "奔跑", "呼喊", "飞翔", "游泳", "漂浮",
    ]

    func requestAuthorization() async -> Bool {
        let status = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }

        switch status {
        case .authorized:
            // Also request microphone permission
            let micStatus = await withCheckedContinuation { continuation in
                AVAudioApplication.requestRecordPermission { granted in
                    continuation.resume(returning: granted)
                }
            }
            isAuthorized = micStatus
            return micStatus
        case .denied, .restricted, .notDetermined:
            isAuthorized = false
            return false
        @unknown default:
            isAuthorized = false
            return false
        }
    }

    func startRecording() async throws {
        if !isAuthorized {
            let authorized = await requestAuthorization()
            guard authorized else {
                errorMessage = "Speech recognition not authorized. Please enable in Settings."
                throw SpeechError.notAuthorized
            }
        }

        // Diagnostic: check speech recognizer availability
        guard let speechRecognizer = speechRecognizer else {
            errorMessage = "Speech recognition not available for zh-CN on this device."
            print("❌ [Speech] SFSpeechRecognizer(zh-CN) is nil — locale not supported")
            throw SpeechError.recognitionRequestFailed
        }
        print("🔍 [Speech] Recognizer locale: \(speechRecognizer.locale.identifier)")
        print("🔍 [Speech] Is available: \(speechRecognizer.isAvailable)")
        print("🔍 [Speech] Supports on-device: \(speechRecognizer.supportsOnDeviceRecognition)")

        // Cancel any existing task and reset state
        recognitionTask?.cancel()
        recognitionTask = nil
        finalContinuation?.resume(returning: ())
        finalContinuation = nil

        // Configure audio session for voice recording
        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.record, mode: .default, options: [.duckOthers, .allowBluetooth])
        try audioSession.setActive(true, options: .notifyOthersOnDeactivation)

        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()

        guard let recognitionRequest = recognitionRequest else {
            throw SpeechError.recognitionRequestFailed
        }

        recognitionRequest.shouldReportPartialResults = true

        // Configure on-device vs server recognition
        // On-device requires downloaded language models; fall back to server if unavailable
        if prefersOnDeviceRecognition && speechRecognizer.supportsOnDeviceRecognition {
            recognitionRequest.requiresOnDeviceRecognition = true
            print("🔍 [Speech] Using on-device recognition")
        } else {
            recognitionRequest.requiresOnDeviceRecognition = false
            print("🔍 [Speech] Using server-based recognition (on-device supported: \(speechRecognizer.supportsOnDeviceRecognition))")
        }

        // Add dream-specific contextual vocabulary for better recognition
        if #available(iOS 16.0, *) {
            recognitionRequest.contextualStrings = Self.dreamContextualVocabulary
        }

        // Start recognition with detailed logging
        recognitionTask = speechRecognizer.recognitionTask(with: recognitionRequest) { [weak self] result, error in
            guard let self = self else { return }

            if let result = result {
                let text = result.bestTranscription.formattedString
                // Only update currentTranscript if the new text has more content.
                // Prevents empty final results from overwriting a good partial transcript.
                Task { @MainActor in
                    if text.count > self.currentTranscript.count {
                        self.currentTranscript = text
                    }
                }
                if !text.isEmpty {
                    print("🎙️ [Speech] Partial: \"\(text.prefix(80))...\" (\(text.count) chars)")
                }
            }

            if let error = error {
                print("❌ [Speech] Recognition error: \(error.localizedDescription)")
                Task { @MainActor in
                    self.errorMessage = error.localizedDescription
                }
            }

            // Log final result and resume continuation
            if result?.isFinal == true {
                let finalText = result?.bestTranscription.formattedString ?? ""
                print("✅ [Speech] Final transcript: \"\(finalText.prefix(100))...\" (\(finalText.count) chars)")
                self.finalContinuation?.resume(returning: ())
                self.finalContinuation = nil
            }
        }

        // Configure audio input
        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)

        inputNode.installTap(onBus: 0, bufferSize: 2048, format: recordingFormat) { buffer, _ in
            recognitionRequest.append(buffer)
        }

        audioEngine.prepare()
        try audioEngine.start()

        await MainActor.run {
            isRecording = true
            isPaused = false
            currentTranscript = ""
        }
    }

    func pauseRecording() {
        guard isRecording, !isPaused else { return }
        audioEngine.pause()
        recognitionRequest?.endAudio()
        isPaused = true
    }

    func resumeRecording() {
        guard isPaused else { return }
        do {
            try audioEngine.start()
            isPaused = false

            // Create new recognition request to continue
            recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
            recognitionRequest?.shouldReportPartialResults = true
            if prefersOnDeviceRecognition && speechRecognizer?.supportsOnDeviceRecognition == true {
                recognitionRequest?.requiresOnDeviceRecognition = true
            } else {
                recognitionRequest?.requiresOnDeviceRecognition = false
            }

            // Re-apply contextual vocabulary on resume
            if #available(iOS 16.0, *) {
                recognitionRequest?.contextualStrings = Self.dreamContextualVocabulary
            }

            if let request = recognitionRequest {
                recognitionTask = speechRecognizer?.recognitionTask(with: request) { [weak self] result, error in
                    guard let self = self else { return }

                    if let result = result {
                        Task { @MainActor in
                            // Append to existing transcript
                            let newText = result.bestTranscription.formattedString
                            if newText.count > self.currentTranscript.count {
                                self.currentTranscript = newText
                            }
                        }
                    }
                }
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func stopRecording() async throws -> String {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)

        // Signal end of audio and wait for the final recognition result
        recognitionRequest?.endAudio()

        // Wait for final result callback (with 3s timeout fallback)
        await withTaskCancellationHandler {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                self.finalContinuation = continuation
                // Fire a timeout so we never hang
                Task {
                    try? await Task.sleep(nanoseconds: 3_000_000_000)
                    self.finalContinuation?.resume(returning: ())
                    self.finalContinuation = nil
                }
            }
        } onCancel: {
            finalContinuation?.resume(returning: ())
            finalContinuation = nil
        }

        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest = nil

        await MainActor.run {
            isRecording = false
            isPaused = false
        }

        // Deactivate audio session
        try? AVAudioSession.sharedInstance().setActive(false)

        let transcript = currentTranscript
        print("🛑 [Speech] Stopped. Final transcript: \"\(transcript.prefix(100))...\" (\(transcript.count) chars)")
        return transcript
    }

    deinit {
        audioEngine.inputNode.removeTap(onBus: 0)
    }
}

// MARK: - Speech Error

enum SpeechError: LocalizedError {
    case notAuthorized
    case recognitionRequestFailed
    case audioEngineFailed
    case noSpeechDetected

    var errorDescription: String? {
        switch self {
        case .notAuthorized:
            return "Speech recognition not authorized. Please enable in Settings > Privacy."
        case .recognitionRequestFailed:
            return "Failed to create speech recognition request."
        case .audioEngineFailed:
            return "Failed to start audio recording."
        case .noSpeechDetected:
            return "No speech was detected. Please try again."
        }
    }
}
