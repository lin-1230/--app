import SwiftUI
import SwiftData

struct RecordingView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel: RecordingViewModel?
    @State private var showProcessDetail = false

    var body: some View {
        ZStack {
            GradientBackground()

            if let vm = viewModel {
                switch vm.recordingState {
                case .idle, .requestingPermission:
                    permissionView
                case .ready:
                    readyView
                case .recording:
                    recordingActiveView
                case .paused:
                    pausedView
                case .reviewingTranscript:
                    transcriptReviewView
                case .stopping, .processing:
                    processingView
                case .completed:
                    completedView
                }
            } else {
                LoadingIndicator(message: "Initializing...")
                    .task {
                        let service = env.makeSpeechService()
                        let aiService = env.makeAIService()
                        let imageService = env.makeImageService()
                        let errorHandler = ErrorHandler()
                        viewModel = RecordingViewModel(
                            speechService: service,
                            aiService: aiService,
                            imageService: imageService,
                            modelContext: modelContext,
                            errorHandler: errorHandler
                        )
                        await viewModel?.requestPermission()
                    }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("取消") {
                    dismiss()
                }
                .foregroundColor(AppTheme.textSecondary)
            }
        }
        .alert("Notice", isPresented: Binding(
            get: { viewModel?.errorMessage != nil },
            set: { if !$0 { viewModel?.errorMessage = nil } }
        )) {
            Button("OK") { viewModel?.errorMessage = nil }
        } message: {
            Text(viewModel?.errorMessage ?? "")
        }
    }

    // MARK: - Permission View

    private var permissionView: some View {
        VStack(spacing: 32) {
            Image(systemName: "mic.badge.plus")
                .font(.system(size: 60))
                .foregroundColor(AppTheme.accentLight)

            VStack(spacing: 12) {
                Text("需要麦克风权限")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(AppTheme.textPrimary)
                Text("Dream Journal needs access to your microphone\nto record your dreams.")
                    .font(.body)
                    .foregroundColor(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
            }

            Button {
                Task { await viewModel?.requestPermission() }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.shield.fill")
                    Text("授予权限")
                }
                .font(.body)
                .fontWeight(.medium)
                .foregroundColor(.white)
                .padding(.horizontal, 32)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(AppTheme.accentGradient)
                )
            }

            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } label: {
                Text("打开设置")
                    .font(.caption)
                    .foregroundColor(AppTheme.textTertiary)
            }
        }
        .padding(40)
    }

    // MARK: - Ready View

    private var readyView: some View {
        VStack(spacing: 24) {
            // Mode switcher
            modeSwitcher
                .padding(.top, 16)

            if viewModel?.inputMode == .text {
                textInputView
            } else {
                voiceReadyView
            }
        }
    }

    private var modeSwitcher: some View {
        HStack(spacing: 0) {
            ForEach(RecordingViewModel.InputMode.allCases, id: \.rawValue) { mode in
                Button {
                    HapticManager.selection()
                    viewModel?.inputMode = mode
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: mode.icon)
                            .font(.caption)
                        Text(mode.rawValue)
                            .font(.subheadline)
                            .fontWeight(viewModel?.inputMode == mode ? .semibold : .regular)
                    }
                    .foregroundColor(viewModel?.inputMode == mode ? .white : AppTheme.textTertiary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        Capsule()
                            .fill(viewModel?.inputMode == mode ? AppTheme.accentColor : Color.clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(
            Capsule()
                .fill(AppTheme.cardBackground)
        )
        .padding(.horizontal, 60)
    }

    // MARK: - Text Input

    private var textInputView: some View {
        VStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text("描述你的梦境...")
                    .font(.caption)
                    .foregroundColor(AppTheme.textTertiary)
                    .padding(.horizontal, 4)

                TextEditor(text: Binding(
                    get: { viewModel?.textInput ?? "" },
                    set: { viewModel?.textInput = $0 }
                ))
                .scrollContentBackground(.hidden)
                .frame(minHeight: 200)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(AppTheme.cardBackground)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(AppTheme.cardBorder, lineWidth: 1)
                )
                .foregroundColor(AppTheme.textPrimary)
                .font(.body)
                .tint(AppTheme.accentLight)
            }
            .padding(.horizontal, 20)

            Button {
                HapticManager.heavyTap()
                Task { await viewModel?.startTextAnalysis() }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "sparkles")
                    Text("做梦 & 分析")
                        .fontWeight(.semibold)
                }
                .font(.body)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(AppTheme.accentGradient)
                )
            }
            .padding(.horizontal, 20)

            Spacer()
        }
    }

    // MARK: - Voice Ready

    private var voiceReadyView: some View {
        VStack(spacing: 40) {
            Spacer()

            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(AppTheme.accentColor.opacity(0.1))
                        .frame(width: 160, height: 160)

                    Circle()
                        .fill(AppTheme.accentColor.opacity(0.05))
                        .frame(width: 200, height: 200)

                    Image(systemName: "mic.fill")
                        .font(.system(size: 48))
                        .foregroundColor(AppTheme.accentLight)
                }

                Text("准备录音")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(AppTheme.textPrimary)

                Text("Describe your dream in as much detail\nas you can remember")
                    .font(.body)
                    .foregroundColor(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
            }

            Button {
                Task { await viewModel?.startRecording() }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "record.circle.fill")
                        .font(.title3)
                    Text("开始录音")
                        .font(.title3)
                        .fontWeight(.semibold)
                }
                .foregroundColor(.white)
                .padding(.horizontal, 40)
                .padding(.vertical, 18)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(
                            LinearGradient(
                                colors: [Color.red.opacity(0.8), Color.red.opacity(0.6)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
                .shadow(color: .red.opacity(0.3), radius: 20, y: 10)
            }

            Spacer()
        }
    }

    // MARK: - Recording Active

    private var recordingActiveView: some View {
        VStack(spacing: 32) {
            Spacer()

            // Audio visualization placeholder
            AudioVisualizationView(isRecording: true)
                .frame(height: 80)

            // Real-time transcript
            ScrollView {
                Text(viewModel?.transcript ?? "")
                    .font(.body)
                    .foregroundColor(AppTheme.textPrimary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }
            .frame(maxHeight: 200)

            VStack(spacing: 16) {
                // Pause button
                Button {
                    viewModel?.pauseRecording()
                    HapticManager.mediumTap()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "pause.fill")
                        Text("暂停")
                    }
                    .font(.body)
                    .fontWeight(.medium)
                    .foregroundColor(AppTheme.textPrimary)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(AppTheme.cardBackground)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(AppTheme.cardBorder, lineWidth: 1)
                    )
                }

                // Stop button
                Button {
                    HapticManager.heavyTap()
                    Task { await viewModel?.stopRecording() }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "stop.fill")
                        Text("停止并分析")
                    }
                    .font(.body)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(AppTheme.accentGradient)
                    )
                }
            }

            Spacer()
        }
    }

    // MARK: - Paused View

    private var pausedView: some View {
        VStack(spacing: 32) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color.yellow.opacity(0.1))
                    .frame(width: 160, height: 160)

                Image(systemName: "pause.circle.fill")
                    .font(.system(size: 64))
                    .foregroundColor(.yellow)
            }

            Text("录音已暂停")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(AppTheme.textPrimary)

            if let transcript = viewModel?.transcript, transcript.isNotEmpty {
                Text(transcript)
                    .font(.body)
                    .foregroundColor(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .lineLimit(8)
            }

            HStack(spacing: 20) {
                Button {
                    Task { await viewModel?.resumeRecording() }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "play.fill")
                        Text("继续")
                    }
                    .font(.body)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(AppTheme.accentGradient)
                    )
                }

                Button {
                    Task { await viewModel?.stopRecording() }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "stop.fill")
                        Text("结束")
                    }
                    .font(.body)
                    .fontWeight(.medium)
                    .foregroundColor(AppTheme.textPrimary)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(AppTheme.cardBackground)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(AppTheme.cardBorder, lineWidth: 1)
                    )
                }
            }

            Spacer()
        }
    }

    // MARK: - Transcript Review View

    private var transcriptReviewView: some View {
        VStack(spacing: 20) {
            Spacer()

            VStack(spacing: 8) {
                Image(systemName: "text.bubble.fill")
                    .font(.system(size: 40))
                    .foregroundColor(AppTheme.accentLight)

                Text("AI 已整理转录")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(AppTheme.textPrimary)

                Text("语音识别错误已由 AI 修正。你可以继续编辑，\n确认后开始梦境分析。")
                    .font(.caption)
                    .foregroundColor(AppTheme.textTertiary)
                    .multilineTextAlignment(.center)
            }

            // Editable transcript
            ScrollView {
                TextEditor(text: Binding(
                    get: { viewModel?.textInput.isEmpty == true ? viewModel?.transcript ?? "" : viewModel?.textInput ?? "" },
                    set: { viewModel?.textInput = $0 }
                ))
                .scrollContentBackground(.hidden)
                .frame(minHeight: 180)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(AppTheme.cardBackground)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(AppTheme.cardBorder, lineWidth: 1)
                )
                .foregroundColor(AppTheme.textPrimary)
                .font(.body)
                .tint(AppTheme.accentLight)
                .padding(.horizontal, 20)
            }
            .frame(maxHeight: 240)

            // Action buttons
            VStack(spacing: 12) {
                Button {
                    HapticManager.heavyTap()
                    viewModel?.continueToAnalysis()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "sparkles")
                        Text("继续 AI 分析")
                            .fontWeight(.semibold)
                    }
                    .font(.body)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(AppTheme.accentGradient)
                    )
                }

                Button {
                    HapticManager.mediumTap()
                    viewModel?.goBackToRecording()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.uturn.backward")
                        Text("返回重新录音")
                    }
                    .font(.body)
                    .fontWeight(.medium)
                    .foregroundColor(AppTheme.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(AppTheme.cardBackground)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(AppTheme.cardBorder, lineWidth: 1)
                    )
                }
            }
            .padding(.horizontal, 20)

            Spacer()
        }
    }

    // MARK: - Processing View

    private var processingView: some View {
        VStack(spacing: 24) {
            Spacer()

            VStack(spacing: 4) {
                Text("正在处理你的梦境")
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundColor(AppTheme.textPrimary)
                if let provider = viewModel?.processingProvider, provider.isNotEmpty {
                    Text("via \(provider)")
                        .font(.caption)
                        .foregroundColor(AppTheme.textTertiary)
                }
            }

            // Progress bar
            if let progress = viewModel?.progress {
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(AppTheme.cardBackground)
                            .frame(height: 4)
                        RoundedRectangle(cornerRadius: 3)
                            .fill(AppTheme.accentGradient)
                            .frame(width: geometry.size.width * progress, height: 4)
                            .animation(.easeOut(duration: 0.5), value: progress)
                    }
                }
                .frame(height: 4)
                .padding(.horizontal, 40)
            }

            // Step-by-step tracker
            if let steps = viewModel?.pipelineSteps {
                VStack(spacing: 0) {
                    ForEach(steps, id: \.step.rawValue) { stepInfo in
                        StepRow(info: stepInfo)
                    }
                }
                .padding(.horizontal, 24)
            }

            Spacer()
        }
    }

    struct StepRow: View {
        let info: RecordingViewModel.PipelineStep

        var body: some View {
            HStack(spacing: 12) {
                Image(systemName: info.status.icon)
                    .font(.title3)
                    .foregroundColor(statusColor)
                    .frame(width: 28)

                VStack(alignment: .leading, spacing: 2) {
                    Text(info.step.rawValue)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(
                            info.status == .pending ? AppTheme.textTertiary : AppTheme.textPrimary
                        )
                    if info.detail.isNotEmpty {
                        Text(info.detail)
                            .font(.caption2)
                            .foregroundColor(info.status == .failed ? .red : AppTheme.textTertiary)
                            .lineLimit(1)
                    }
                }

                Spacer()

                if info.status == .running {
                    ProgressView()
                        .scaleEffect(0.7)
                        .tint(AppTheme.accentLight)
                }
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(info.status == .running ? AppTheme.accentColor.opacity(0.08) : Color.clear)
            )

            if info.step != .save {
                Rectangle()
                    .fill(AppTheme.cardBorder)
                    .frame(width: 2, height: 8)
                    .padding(.leading, 25)
            }
        }

        var statusColor: Color {
            switch info.status {
            case .pending: return AppTheme.textTertiary.opacity(0.4)
            case .running: return AppTheme.accentLight
            case .success: return .green
            case .failed: return .red
            case .skipped: return .orange.opacity(0.6)
            }
        }
    }

    // MARK: - Completed View

    private var completedView: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Success header
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color.green.opacity(0.15))
                            .frame(width: 80, height: 80)
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 40))
                            .foregroundColor(.green)
                    }

                    Text("梦境已捕获！")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(AppTheme.textPrimary)

                    if let analysis = viewModel?.analysisResult {
                        Text(analysis.title)
                            .font(.headline)
                            .foregroundColor(AppTheme.accentLight)
                    }
                }
                .padding(.top, 20)

                // Analysis results
                if let analysis = viewModel?.analysisResult {
                    analysisPreviewView(analysis)
                }

                // Polished story preview
                if let story = viewModel?.polishedStory {
                    GlassMorphismView {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("润色故事", systemImage: "text.book.closed.fill")
                                .font(.headline)
                                .foregroundColor(AppTheme.textPrimary)

                            Text(story.polishedText.truncated(to: 300))
                                .font(.body)
                                .foregroundColor(AppTheme.textSecondary)
                                .lineSpacing(4)
                        }
                    }
                }

                // Generated image
                if let imageData = viewModel?.generatedImageData,
                   let uiImage = UIImage(data: imageData) {
                    GlassMorphismView {
                        VStack(spacing: 12) {
                            Label("梦境插画", systemImage: "photo.artframe")
                                .font(.headline)
                                .foregroundColor(AppTheme.textPrimary)

                            Image(uiImage: uiImage)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .frame(maxHeight: 300)
                        }
                    }
                }

                // Actions
                VStack(spacing: 12) {
                    Button {
                        dismiss()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "book.pages.fill")
                            Text("查看日记")
                        }
                        .font(.body)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(AppTheme.accentGradient)
                        )
                    }

                    Button {
                        viewModel?.reset()
                        Task { await viewModel?.requestPermission() }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "mic.fill")
                            Text("记录另一个梦")
                        }
                        .font(.body)
                        .fontWeight(.medium)
                        .foregroundColor(AppTheme.textPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(AppTheme.cardBackground)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(AppTheme.cardBorder, lineWidth: 1)
                        )
                    }
                }
                .padding(.bottom, 30)
            }
            .padding(.horizontal, 20)
        }
    }

    // MARK: - Analysis Preview

    private func analysisPreviewView(_ analysis: DreamAnalysisResult) -> some View {
        GlassMorphismView {
            VStack(alignment: .leading, spacing: 12) {
                Label("梦境分析", systemImage: "brain.head.profile")
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)

                // Characters
                if !analysis.characters.isEmpty {
                    elementRow(
                        icon: "person.2.fill",
                        title: "角色",
                        items: analysis.characters.map { "\($0.name) (\($0.role))" }
                    )
                }

                // Locations
                if !analysis.locations.isEmpty {
                    elementRow(
                        icon: "mappin.and.ellipse",
                        title: "地点",
                        items: analysis.locations.map(\.name)
                    )
                }

                // Emotions
                if !analysis.emotions.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(analysis.emotions.prefix(5), id: \.name) { emotion in
                            EmotionTag(emotion: emotion.name, size: .small)
                        }
                    }
                }

                // Summary
                Text(analysis.storySummary)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
                    .lineSpacing(2)
            }
        }
    }

    private func elementRow(icon: String, title: String, items: [String]) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundColor(AppTheme.accentLight)
                .frame(width: 16)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(AppTheme.textSecondary)
                Text(items.joined(separator: ", "))
                    .font(.caption2)
                    .foregroundColor(AppTheme.textTertiary)
            }
        }
    }

    // Step status colors now handled by StepRow.statusColor
}

// MARK: - Audio Visualization

struct AudioVisualizationView: View {
    let isRecording: Bool
    let barCount: Int = 20

    @State private var animationValues: [CGFloat] = Array(repeating: 0, count: 20)

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<barCount, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(AppTheme.accentGradient)
                    .frame(width: 3, height: max(4, animationValues[safe: index] ?? 4))
                    .animation(
                        .easeInOut(duration: .random(in: 0.3...0.8))
                        .repeatForever(autoreverses: true),
                        value: animationValues[safe: index]
                    )
            }
        }
        .onAppear {
            if isRecording {
                startAnimation()
            }
        }
        .onChange(of: isRecording) { _, newValue in
            if newValue {
                startAnimation()
            } else {
                animationValues = Array(repeating: 4, count: barCount)
            }
        }
    }

    private func startAnimation() {
        Timer.scheduledTimer(withTimeInterval: 0.15, repeats: true) { timer in
            guard isRecording else {
                timer.invalidate()
                return
            }
            for i in 0..<barCount {
                animationValues[i] = CGFloat.random(in: 8...64)
            }
        }
    }
}

#Preview {
    NavigationStack {
        RecordingView()
            .environment(AppEnvironment())
            .modelContainer(.preview)
    }
}
