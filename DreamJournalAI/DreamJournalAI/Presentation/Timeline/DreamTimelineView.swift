import SwiftUI
import SwiftData

struct DreamTimelineView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var modelContext

    @State private var viewModel: DreamTimelineViewModel?
    @State private var showRecording = false
    @State private var selectedDream: Dream?
    @State private var showingDeleteAlert = false
    @State private var dreamToDelete: Dream?

    // Filter sheet
    @State private var showFilterSheet = false

    var body: some View {
        ZStack {
            GradientBackground()

            if let vm = viewModel {
                VStack(spacing: 0) {
                    // Header
                    headerView

                    // Search bar
                    SearchBar(text: Binding(
                        get: { vm.searchText },
                        set: { vm.search($0) }
                    ))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)

                    // Filter chips
                    filterChipsView
                        .padding(.horizontal, 16)
                        .padding(.bottom, 8)

                    // Content
                    if vm.isLoading {
                        Spacer()
                        VStack(spacing: 16) {
                            ShimmerLoadingCard()
                            ShimmerLoadingCard()
                            ShimmerLoadingCard()
                        }
                        .padding(.horizontal, 16)
                        Spacer()
                    } else if vm.filteredDreams.isEmpty {
                        Spacer()
                        EmptyStateView(
                            icon: vm.searchText.isNotEmpty ? "magnifyingglass" : "moon.zzz.fill",
                            title: vm.searchText.isNotEmpty ? "无结果" : "No Dreams Yet",
                            subtitle: vm.searchText.isNotEmpty
                                ? "Try a different search term"
                                : "Record your first dream to begin\nyour dream journal journey",
                            actionTitle: vm.searchText.isNotEmpty ? nil : "Record a Dream",
                            onAction: vm.searchText.isNotEmpty ? nil : { showRecording = true }
                        )
                        Spacer()
                    } else {
                        dreamListView
                    }
                }
            } else {
                LoadingIndicator(message: "Loading dreams...")
                    .task {
                        let repo = env.makeDreamRepository(context: modelContext)
                        let vm = DreamTimelineViewModel(repository: repo)
                        viewModel = vm
                        await vm.loadDreams()
                    }
            }
        }
        .navigationTitle("梦境日记")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    HapticManager.mediumTap()
                    showRecording = true
                } label: {
                    Image(systemName: "mic.circle.fill")
                        .font(.title2)
                        .foregroundColor(AppTheme.accentLight)
                }
            }
        }
        .fullScreenCover(isPresented: $showRecording) {
            NavigationStack {
                RecordingView()
            }
        }
        .sheet(item: $selectedDream) { dream in
            NavigationStack {
                DreamDetailView(dream: dream)
            }
        }
        .alert("Delete Dream", isPresented: $showingDeleteAlert) {
            Button("取消", role: .cancel) {}
            Button("Delete", role: .destructive) {
                if let dream = dreamToDelete {
                    Task { await viewModel?.deleteDream(dream) }
                }
            }
        } message: {
            Text("This action cannot be undone. The dream and all its data will be permanently deleted.")
        }
        .refreshable {
            await viewModel?.loadDreams()
        }
    }

    // MARK: - Header

    private var headerView: some View {
        VStack(spacing: 0) {
            if let vm = viewModel, vm.hasDreams {
                HStack(spacing: 20) {
                    statBadge(label: "Total", value: "\(vm.totalDreamCount)", icon: "moon.stars.fill")
                    statBadge(label: "This Week", value: "\(vm.thisWeekCount)", icon: "calendar")
                    statBadge(label: "Favorites", value: "\(vm.favoriteCount)", icon: "star.fill")
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
        }
    }

    private func statBadge(label: String, value: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption2)
                .foregroundColor(AppTheme.accentLight)
            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(AppTheme.textPrimary)
                Text(label)
                    .font(.caption2)
                    .foregroundColor(AppTheme.textTertiary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(AppTheme.cardBackground)
        )
    }

    // MARK: - Filter Chips

    private var filterChipsView: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(FilterOption.allCases.prefix(6), id: \.rawValue) { filter in
                    FilterChip(
                        title: filter.rawValue,
                        isSelected: viewModel?.selectedFilter == filter
                    ) {
                        HapticManager.selection()
                        viewModel?.applyFilter(filter)
                    }
                }

                // Sort button
                Menu {
                    ForEach(SortOption.allCases, id: \.rawValue) { sort in
                        Button {
                            viewModel?.applySort(sort)
                        } label: {
                            HStack {
                                Text(sort.rawValue)
                                if viewModel?.selectedSort == sort {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.up.arrow.down")
                            .font(.caption2)
                        Text(viewModel?.selectedSort.rawValue ?? "Sort")
                            .font(.caption)
                    }
                    .foregroundColor(AppTheme.textSecondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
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
            .padding(.horizontal, 0)
        }
    }

    // MARK: - Dream List

    private var dreamListView: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                if let vm = viewModel {
                    ForEach(Array(vm.filteredDreams.enumerated()), id: \.element.id) { index, dream in
                        DreamCard(
                            dream: dream,
                            onTap: { selectedDream = dream },
                            onFavoriteToggle: {
                                Task { await vm.toggleFavorite(dream) }
                            }
                        )
                        .staggeredAppear(index: index)
                        .contextMenu {
                            Button {
                                Task { await vm.toggleFavorite(dream) }
                            } label: {
                                Label(
                                    dream.isFavorite ? "Unfavorite" : "Favorite",
                                    systemImage: dream.isFavorite ? "star.slash" : "star"
                                )
                            }

                            Button(role: .destructive) {
                                dreamToDelete = dream
                                showingDeleteAlert = true
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
    }
}

// MARK: - Filter Chip

struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .fontWeight(isSelected ? .semibold : .regular)
                .foregroundColor(isSelected ? .white : AppTheme.textSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(isSelected ? AppTheme.accentColor : AppTheme.cardBackground)
                )
                .overlay(
                    Capsule()
                        .stroke(
                            isSelected ? Color.clear : AppTheme.cardBorder,
                            lineWidth: 0.5
                        )
                )
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.2), value: isSelected)
    }
}

#Preview {
    NavigationStack {
        DreamTimelineView()
            .environment(AppEnvironment())
            .modelContainer(.preview)
    }
}
