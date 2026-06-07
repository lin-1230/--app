import Foundation

/// Protocol for speech recognition services
protocol SpeechService: Sendable {
    /// Whether recording is currently active
    var isRecording: Bool { get }

    /// Whether recording is paused
    var isPaused: Bool { get }

    /// Current transcript text (updates in real-time during recording)
    var currentTranscript: String { get async }

    /// Request microphone and speech recognition permissions
    func requestAuthorization() async -> Bool

    /// Start recording and transcribing
    func startRecording() async throws

    /// Pause the current recording (can be resumed)
    func pauseRecording()

    /// Resume a paused recording
    func resumeRecording()

    /// Stop recording and return the final transcript
    func stopRecording() async throws -> String
}
