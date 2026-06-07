import SwiftUI
import SwiftData

struct DreamDetailView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let dream: Dream
    @State private var viewModel: DreamDetailViewModel?
    @State private var selectedTab = 0

    enum DetailTab: String, CaseIterable {
        case story = "故事"
        case analysis = "分析"
        case illustration = "插画"
    }

    var body: some View {
        ZStack {
            GradientBackground()

            if let vm = viewModel {
                ScrollView {
                    VStack(spacing: 20) {
                        // Header card
                        headerCard

                        // Tab selector
                        tabSelector

                        // Tab content
                        switch selectedTab {
                        case 0: storyTab
                        case 1: analysisTab
                        case 2: illustrationTab(vm: vm)
                        default: EmptyView()
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 30)
                }
            } else {
                LoadingIndicator(message: "加载梦境...")
                    .task {
                        let vm = DreamDetailViewModel(
                            dream: dream,
                            aiService: env.makeAIService(),
                            imageService: env.makeImageService(),
                            modelContext: modelContext
                        )
                        viewModel = vm
                    }
            }
        }
        .navigationTitle(dream.title.orPlaceholder)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                if let vm = viewModel {
                    Button {
                        vm.toggleFavorite()
                    } label: {
                        Image(systemName: dream.isFavorite ? "star.fill" : "star")
                            .foregroundColor(dream.isFavorite ? .yellow : AppTheme.textTertiary)
                    }
                }
            }
        }
    }

    // MARK: - Header

    private var headerCard: some View {
        GlassMorphismView(intensity: .medium) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(dream.createdAt.dreamFormat)
                            .font(.caption)
                            .foregroundColor(AppTheme.textTertiary)

                        Text(dream.title.orPlaceholder)
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundColor(AppTheme.textPrimary)
                    }

                    Spacer()

                    // Dream type badge
                    HStack(spacing: 4) {
                        Image(systemName: dream.dreamTypeIcon)
                            .font(.caption2)
                        Text(dream.dreamType.capitalized)
                            .font(.caption2)
                    }
                    .foregroundColor(AppTheme.accentLight)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(AppTheme.accentColor.opacity(0.15))
                    )
                }

                // Emotion tags
                if !dream.emotionNames.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(dream.emotionNames, id: \.self) { emotion in
                                EmotionTag(emotion: emotion, size: .medium)
                            }
                        }
                    }
                }

                // Status
                StatusBadge(status: dream.analysisStatus)
            }
        }
    }

    // MARK: - Tab Selector

    private var tabSelector: some View {
        HStack(spacing: 0) {
            ForEach(Array(DetailTab.allCases.enumerated()), id: \.element.rawValue) { index, tab in
                Button {
                    withAnimation(.easeOut(duration: 0.2)) {
                        selectedTab = index
                    }
                    HapticManager.selection()
                } label: {
                    VStack(spacing: 8) {
                        Text(tab.rawValue)
                            .font(.subheadline)
                            .fontWeight(selectedTab == index ? .semibold : .regular)
                            .foregroundColor(
                                selectedTab == index
                                    ? AppTheme.textPrimary
                                    : AppTheme.textTertiary
                            )

                        Rectangle()
                            .fill(
                                selectedTab == index
                                    ? AppTheme.accentColor
                                    : Color.clear
                            )
                            .frame(height: 2)
                    }
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: - Story Tab

    private var storyTab: some View {
        VStack(spacing: 16) {
            if dream.polishedStory.isNotEmpty {
                GlassMorphismView {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("润色故事", systemImage: "text.book.closed.fill")
                            .font(.headline)
                            .foregroundColor(AppTheme.textPrimary)

                        Text(dream.polishedStory)
                            .font(.body)
                            .foregroundColor(AppTheme.textSecondary)
                            .lineSpacing(6)
                            .fixedSize(horizontal: false, vertical: true)

                        HStack {
                            Image(systemName: "clock")
                                .font(.caption2)
                                .foregroundColor(AppTheme.textTertiary)
                            Text("\(dream.polishedStory.readingTimeMinutes) 分钟 · \(dream.polishedStory.wordCount) 字")
                                .font(.caption2)
                                .foregroundColor(AppTheme.textTertiary)
                        }
                    }
                }
            }

            // Original transcript
            GlassMorphismView(intensity: .light) {
                VStack(alignment: .leading, spacing: 8) {
                    Label("原始录音", systemImage: "waveform")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)

                    Text(dream.rawTranscript)
                        .font(.callout)
                        .foregroundColor(AppTheme.textTertiary)
                        .italic()
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    // MARK: - Analysis Tab

    private var analysisTab: some View {
        VStack(spacing: 16) {
            // Characters
            if !dream.characterNames.isEmpty {
                GlassMorphismView {
                    analysisSection(
                        icon: "person.2.fill",
                        title: "角色",
                        color: .blue
                    ) {
                        ForEach(Array(zip(dream.characterNames, dream.characterRoles)), id: \.0) { name, role in
                            HStack {
                                Circle()
                                    .fill(roleColor(role))
                                    .frame(width: 8, height: 8)
                                Text(name)
                                    .font(.body)
                                    .foregroundColor(AppTheme.textPrimary)
                                Spacer()
                                Text(role.capitalized)
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textTertiary)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }

            // Locations
            if !dream.locationNames.isEmpty {
                GlassMorphismView {
                    analysisSection(
                        icon: "mappin.and.ellipse",
                        title: "地点",
                        color: .green
                    ) {
                        ForEach(dream.locationNames, id: \.self) { location in
                            HStack {
                                Image(systemName: "circle.fill")
                                    .font(.system(size: 6))
                                    .foregroundColor(.green.opacity(0.6))
                                Text(location)
                                    .font(.body)
                                    .foregroundColor(AppTheme.textPrimary)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }

            // Objects
            if !dream.objectNames.isEmpty {
                GlassMorphismView {
                    analysisSection(
                        icon: "cube.fill",
                        title: "物品",
                        color: .orange
                    ) {
                        FlowLayout(spacing: 8) {
                            ForEach(dream.objectNames, id: \.self) { object in
                                Text(object)
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textSecondary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule()
                                            .fill(AppTheme.cardBackground)
                                    )
                                    .overlay(
                                        Capsule()
                                            .stroke(AppTheme.cardBorder, lineWidth: 0.5)
                                    )
                            }
                        }
                    }
                }
            }

            // Themes
            if !dream.themes.isEmpty {
                GlassMorphismView {
                    analysisSection(
                        icon: "tag.fill",
                        title: "主题",
                        color: .purple
                    ) {
                        FlowLayout(spacing: 8) {
                            ForEach(dream.themes, id: \.self) { theme in
                                Text(theme.capitalized)
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .foregroundColor(AppTheme.accentLight)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule()
                                            .fill(AppTheme.accentColor.opacity(0.15))
                                    )
                            }
                        }
                    }
                }
            }

            // Summary
            if dream.storySummary.isNotEmpty {
                GlassMorphismView {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("总结", systemImage: "text.alignleft")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textSecondary)
                        Text(dream.storySummary)
                            .font(.callout)
                            .foregroundColor(AppTheme.textPrimary)
                            .lineSpacing(4)
                    }
                }
            }
        }
    }

    // MARK: - Illustration Tab

    private func illustrationTab(vm: DreamDetailViewModel) -> some View {
        VStack(spacing: 16) {
            if let imageData = vm.generatedImage?.imageData ?? dream.imageData,
               let uiImage = UIImage(data: imageData) {
                // Display existing image
                GlassMorphismView {
                    VStack(spacing: 16) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: 12))

                        // Action buttons
                        HStack(spacing: 16) {
                            Button {
                                Task { await vm.saveImageToPhotos() }
                            } label: {
                                Label("保存", systemImage: "square.and.arrow.down")
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textPrimary)
                            }
                            .buttonStyle(.bordered)

                            if let imageData = vm.generatedImage?.imageData ?? dream.imageData,
                               let image = UIImage(data: imageData) {
                                ShareLink(
                                    item: Image(uiImage: image),
                                    preview: SharePreview(
                                        dream.title.orPlaceholder,
                                        image: Image(uiImage: image)
                                    )
                                ) {
                                    Label("分享", systemImage: "square.and.arrow.up")
                                        .font(.caption)
                                        .foregroundColor(AppTheme.textPrimary)
                                }
                            }

                            Button {
                                Task {
                                    await vm.generateImage(
                                        prompt: dream.imagePrompt,
                                        negativePrompt: dream.negativePrompt
                                    )
                                }
                            } label: {
                                Label("重新生成", systemImage: "arrow.triangle.2.circlepath")
                                    .font(.caption)
                                    .foregroundColor(AppTheme.accentLight)
                            }
                            .buttonStyle(.bordered)
                            .disabled(vm.isGeneratingImage)
                        }
                    }
                }
            } else if dream.imagePrompt.isNotEmpty {
                // No image yet, show generate option
                GlassMorphismView {
                    VStack(spacing: 20) {
                        Image(systemName: "photo.artframe")
                            .font(.system(size: 48))
                            .foregroundColor(AppTheme.textTertiary)

                        Text("还没有生成梦境插画")
                            .font(.body)
                            .foregroundColor(AppTheme.textSecondary)

                        if dream.imagePrompt.isNotEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("提示词预览：")
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textTertiary)
                                Text(dream.imagePrompt)
                                    .font(.caption2)
                                    .foregroundColor(AppTheme.textSecondary)
                                    .lineLimit(4)
                            }
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(AppTheme.cardBackground)
                            )
                        }

                        if vm.isGeneratingImage {
                            LoadingIndicator(message: "Generating illustration...")
                        } else {
                            Button {
                                Task {
                                    await vm.generateImage(
                                        prompt: dream.imagePrompt,
                                        negativePrompt: dream.negativePrompt
                                    )
                                }
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "sparkles")
                                    Text("生成插画")
                                }
                                .font(.body)
                                .fontWeight(.semibold)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(
                                    RoundedRectangle(cornerRadius: 16)
                                        .fill(AppTheme.accentGradient)
                                )
                            }
                        }
                    }
                    .padding(24)
                }
            } else {
                // No prompts available
                GlassMorphismView {
                    VStack(spacing: 12) {
                        Image(systemName: "sparkles.square.fill.on.square")
                            .font(.system(size: 40))
                            .foregroundColor(AppTheme.textTertiary)
                        Text("暂无图像提示词")
                            .font(.body)
                            .foregroundColor(AppTheme.textSecondary)
                        Text("Image prompts are generated during dream analysis")
                            .font(.caption)
                            .foregroundColor(AppTheme.textTertiary)
                    }
                    .padding(32)
                }
            }
        }
    }

    // MARK: - Helpers

    private func analysisSection<Content: View>(
        icon: String,
        title: String,
        color: Color,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(color)
            content()
        }
    }

    private func roleColor(_ role: String) -> Color {
        switch role.lowercased() {
        case "family": return .blue
        case "friend": return .green
        case "stranger": return .orange
        case "fictional": return .purple
        case "animal": return .teal
        default: return AppTheme.textTertiary
        }
    }
}

// MARK: - Flow Layout

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrange(proposal.width ?? 0, subviews: subviews)
        return CGSize(width: proposal.width ?? result.width, height: result.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var currentX: CGFloat = bounds.minX
        var currentY: CGFloat = bounds.minY
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)

            if currentX + size.width > bounds.maxX && currentX > bounds.minX {
                currentX = bounds.minX
                currentY += lineHeight + spacing
                lineHeight = 0
            }

            subview.place(
                at: CGPoint(x: currentX, y: currentY),
                proposal: ProposedViewSize(size)
            )

            currentX += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
    }

    private func arrange(_ maxWidth: CGFloat, subviews: Subviews) -> (width: CGFloat, height: CGFloat) {
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)

            if currentX + size.width > maxWidth && currentX > 0 {
                currentX = 0
                currentY += lineHeight + spacing
                lineHeight = 0
            }

            currentX += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }

        return (maxWidth, currentY + lineHeight)
    }
}

#Preview {
    NavigationStack {
        DreamDetailView(dream: Dream.sampleDreams[0])
            .environment(AppEnvironment())
            .modelContainer(.preview)
    }
}
