import SwiftUI
import SwiftData

struct DreamUniverseView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var modelContext

    @State private var viewModel: DreamUniverseViewModel?
    @State private var showInsightDetail = false

    var body: some View {
        ZStack {
            GradientBackground()

            if let vm = viewModel {
                if vm.isLoading && vm.totalDreams == 0 {
                    LoadingIndicator(message: "Exploring your dream universe...")
                } else {
                    ScrollView {
                        VStack(spacing: 20) {
                            // Time range selector
                            timeRangeSelector

                            // Stats cards
                            statsRow

                            // AI Insight
                            if let insight = vm.aiInsight {
                                insightCard(insight)
                            } else if !vm.isGeneratingInsight {
                                generateInsightButton
                            }

                            // Recurring characters
                            if !vm.recurringCharacters.isEmpty {
                                recurringCharactersCard
                            }

                            // Recurring locations
                            if !vm.recurringLocations.isEmpty {
                                recurringLocationsCard
                            }

                            // Emotion trends
                            if !vm.emotionTrends.isEmpty {
                                emotionTrendsCard
                            }

                            // Dream frequency by day
                            if !vm.dreamFrequencyByDay.isEmpty {
                                dreamFrequencyCard
                            }

                            // Character relationships
                            if !vm.characterRelationships.isEmpty {
                                characterRelationshipsCard
                            }

                            Spacer(minLength: 30)
                        }
                        .padding(.horizontal, 16)
                    }
                    .refreshable {
                        await vm.loadData()
                        await vm.generateAIInsight()
                    }
                }
            } else {
                LoadingIndicator(message: "Loading universe...")
                    .task {
                        let repo = env.makeUniverseRepository(context: modelContext)
                        let vm = DreamUniverseViewModel(
                            repository: repo,
                            aiService: env.makeAIService()
                        )
                        viewModel = vm
                        await vm.loadData()
                        await vm.generateAIInsight()
                    }
            }
        }
        .navigationTitle("梦境宇宙")
        .navigationBarTitleDisplayMode(.large)
    }

    // MARK: - Time Range Selector

    private var timeRangeSelector: some View {
        HStack(spacing: 4) {
            ForEach(DreamUniverseViewModel.TimeRange.allCases, id: \.rawValue) { range in
                Button {
                    viewModel?.changeTimeRange(range)
                } label: {
                    Text(range.rawValue)
                        .font(.caption)
                        .fontWeight(viewModel?.selectedTimeRange == range ? .semibold : .regular)
                        .foregroundColor(
                            viewModel?.selectedTimeRange == range
                                ? .white
                                : AppTheme.textSecondary
                        )
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(
                                    viewModel?.selectedTimeRange == range
                                        ? AppTheme.accentColor
                                        : AppTheme.cardBackground
                                )
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(AppTheme.cardBackground)
        )
    }

    // MARK: - Stats Row

    private var statsRow: some View {
        HStack(spacing: 12) {
            statCard(
                value: "\(viewModel?.totalDreams ?? 0)",
                label: "Total Dreams",
                icon: "moon.stars.fill",
                color: AppTheme.accentLight
            )
            statCard(
                value: String(format: "%.0f", viewModel?.averageDreamLength ?? 0),
                label: "Avg. Length",
                icon: "text.alignleft",
                color: AppTheme.emotionCalm
            )
            statCard(
                value: "\(viewModel?.characterRelationships.count ?? 0)",
                label: "Connections",
                icon: "person.2.fill",
                color: AppTheme.emotionJoy
            )
        }
    }

    private func statCard(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)

            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(AppTheme.textPrimary)

            Text(label)
                .font(.caption2)
                .foregroundColor(AppTheme.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(AppTheme.cardBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppTheme.cardBorder, lineWidth: 1)
        )
    }

    // MARK: - Insight Card

    private var generateInsightButton: some View {
        GlassMorphismView {
            VStack(spacing: 16) {
                Image(systemName: "sparkles")
                    .font(.title)
                    .foregroundColor(AppTheme.accentLight)

                VStack(spacing: 8) {
                    Text("生成梦境洞察")
                        .font(.headline)
                        .foregroundColor(AppTheme.textPrimary)
                    Text("AI will analyze patterns across your dreams\nto reveal hidden connections and meanings")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                        .multilineTextAlignment(.center)
                }

                if viewModel?.isGeneratingInsight == true {
                    ProgressView()
                        .tint(AppTheme.accentLight)
                } else {
                    Button {
                        Task { await viewModel?.generateAIInsight() }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "brain.head.profile")
                            Text("分析我的梦境")
                        }
                        .font(.body)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 14)
                                .fill(AppTheme.accentGradient)
                        )
                    }
                }
            }
        }
    }

    private func insightCard(_ insight: String) -> some View {
        GlassMorphismView(intensity: .medium) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("AI 洞察", systemImage: "sparkles")
                        .font(.headline)
                        .foregroundColor(AppTheme.accentLight)
                    Spacer()
                    Button {
                        Task { await viewModel?.generateAIInsight() }
                    } label: {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.caption)
                            .foregroundColor(AppTheme.textTertiary)
                    }
                }

                Text(insight)
                    .font(.body)
                    .foregroundColor(AppTheme.textSecondary)
                    .lineSpacing(6)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - Recurring Characters

    private var recurringCharactersCard: some View {
        GlassMorphismView {
            VStack(alignment: .leading, spacing: 12) {
                Label("Recurring Characters", systemImage: "person.2.fill")
                    .font(.headline)
                    .foregroundColor(.blue)

                if let vm = viewModel {
                    ForEach(vm.recurringCharacters.prefix(5), id: \.name) { character in
                        HStack {
                            Circle()
                                .fill(characterRoleColor(character.role))
                                .frame(width: 10, height: 10)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(character.name)
                                    .font(.body)
                                    .foregroundColor(AppTheme.textPrimary)
                                Text(character.role.capitalized)
                                    .font(.caption2)
                                    .foregroundColor(AppTheme.textTertiary)
                            }

                            Spacer()

                            Text("\(character.count)×")
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundColor(AppTheme.accentLight)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(
                                    Capsule()
                                        .fill(AppTheme.accentColor.opacity(0.15))
                                )
                        }
                    }
                }
            }
        }
    }

    // MARK: - Recurring Locations

    private var recurringLocationsCard: some View {
        GlassMorphismView {
            VStack(alignment: .leading, spacing: 12) {
                Label("Recurring Locations", systemImage: "mappin.and.ellipse")
                    .font(.headline)
                    .foregroundColor(.green)

                if let vm = viewModel {
                    ForEach(vm.recurringLocations.prefix(5), id: \.name) { location in
                        HStack {
                            Image(systemName: "mappin.circle.fill")
                                .font(.body)
                                .foregroundColor(.green.opacity(0.7))

                            Text(location.name)
                                .font(.body)
                                .foregroundColor(AppTheme.textPrimary)

                            Spacer()

                            Text("\(location.count)×")
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundColor(.green)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(
                                    Capsule()
                                        .fill(Color.green.opacity(0.15))
                                )
                        }
                    }
                }
            }
        }
    }

    // MARK: - Emotion Trends

    private var emotionTrendsCard: some View {
        GlassMorphismView {
            VStack(alignment: .leading, spacing: 12) {
                Label("Emotion Trends", systemImage: "heart.text.square.fill")
                    .font(.headline)
                    .foregroundColor(.pink)

                if let vm = viewModel {
                    // Horizontal bar chart
                    VStack(spacing: 8) {
                        let maxCount = Double(vm.emotionTrends.first?.count ?? 1)
                        ForEach(vm.emotionTrends.prefix(8), id: \.emotion) { trend in
                            HStack(spacing: 8) {
                                Text(trend.emotion.capitalized)
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textSecondary)
                                    .frame(width: 80, alignment: .leading)

                                GeometryReader { geometry in
                                    ZStack(alignment: .leading) {
                                        RoundedRectangle(cornerRadius: 3)
                                            .fill(AppTheme.cardBackground)
                                            .frame(height: 8)

                                        RoundedRectangle(cornerRadius: 3)
                                            .fill(AppTheme.emotionColor(for: trend.emotion))
                                            .frame(
                                                width: geometry.size.width * (Double(trend.count) / maxCount),
                                                height: 8
                                            )
                                            .animation(.easeOut(duration: 0.5), value: trend.count)
                                    }
                                }
                                .frame(height: 8)

                                Text("\(trend.count)")
                                    .font(.caption2)
                                    .foregroundColor(AppTheme.textTertiary)
                                    .frame(width: 24, alignment: .trailing)
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Dream Frequency

    private var dreamFrequencyCard: some View {
        GlassMorphismView {
            VStack(alignment: .leading, spacing: 12) {
                Label("Dream Frequency", systemImage: "chart.bar.fill")
                    .font(.headline)
                    .foregroundColor(.orange)

                if let vm = viewModel {
                    let maxCount = Double(vm.dreamFrequencyByDay.map(\.count).max() ?? 1)
                    HStack(alignment: .bottom, spacing: 8) {
                        ForEach(vm.dreamFrequencyByDay, id: \.dayOfWeek) { day in
                            VStack(spacing: 4) {
                                Text("\(day.count)")
                                    .font(.caption2)
                                    .foregroundColor(AppTheme.textTertiary)

                                RoundedRectangle(cornerRadius: 3)
                                    .fill(AppTheme.accentGradient)
                                    .frame(
                                        width: 30,
                                        height: max(8, 80 * (Double(day.count) / maxCount))
                                    )
                                    .animation(.easeOut(duration: 0.5), value: day.count)

                                Text(String(day.dayOfWeek.prefix(3)))
                                    .font(.caption2)
                                    .foregroundColor(AppTheme.textTertiary)
                            }
                        }
                    }
                    .frame(height: 120)
                }
            }
        }
    }

    // MARK: - Character Relationships

    private var characterRelationshipsCard: some View {
        GlassMorphismView {
            VStack(alignment: .leading, spacing: 12) {
                Label("Character Connections", systemImage: "circle.hexagongrid.fill")
                    .font(.headline)
                    .foregroundColor(.purple)

                if let vm = viewModel {
                    ForEach(Array(vm.characterRelationships.prefix(5).enumerated()), id: \.offset) { _, rel in
                        HStack {
                            Text(rel.characterA)
                                .font(.caption)
                                .foregroundColor(AppTheme.textPrimary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    Capsule()
                                        .fill(Color.blue.opacity(0.15))
                                )

                            Text("+")
                                .font(.caption2)
                                .foregroundColor(AppTheme.textTertiary)

                            Text(rel.characterB)
                                .font(.caption)
                                .foregroundColor(AppTheme.textPrimary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    Capsule()
                                        .fill(Color.purple.opacity(0.15))
                                )

                            Spacer()

                            Text("\(rel.count) dream\(rel.count > 1 ? "s" : "")")
                                .font(.caption2)
                                .foregroundColor(AppTheme.textTertiary)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Helpers

    private func characterRoleColor(_ role: String) -> Color {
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

#Preview {
    NavigationStack {
        DreamUniverseView()
            .environment(AppEnvironment())
            .modelContainer(.preview)
    }
}
