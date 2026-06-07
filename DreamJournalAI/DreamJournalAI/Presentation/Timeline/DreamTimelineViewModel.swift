import Foundation
import SwiftUI
import SwiftData
import Observation

@MainActor
@Observable
final class DreamTimelineViewModel {
    private let repository: DreamRepository
    private let errorHandler = ErrorHandler()

    var dreams: [Dream] = []
    var searchText: String = ""
    var selectedSort: SortOption = .newest
    var selectedFilter: FilterOption = .all

    var isLoading = false
    var showError: ErrorHandler.AppError?

    var filteredDreams: [Dream] {
        // Additional in-memory filtering if needed
        var result = dreams
        if searchText.isNotEmpty {
            result = dreams.filter {
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                $0.rawTranscript.localizedCaseInsensitiveContains(searchText)
            }
        }
        return result
    }

    init(repository: DreamRepository) {
        self.repository = repository
    }

    func loadDreams() async {
        isLoading = true
        defer { isLoading = false }

        do {
            dreams = try await repository.fetchAllDreams(
                sortBy: selectedSort,
                filter: selectedFilter,
                searchText: searchText
            )
        } catch {
            errorHandler.handle(error, category: .storage)
            showError = errorHandler.currentError
        }
    }

    func toggleFavorite(_ dream: Dream) async {
        do {
            try await repository.toggleFavorite(dream)
            await loadDreams()
        } catch {
            errorHandler.handle(error, category: .storage)
        }
    }

    func deleteDream(_ dream: Dream) async {
        do {
            try await repository.deleteDream(dream)
            await loadDreams()
            HapticManager.success()
        } catch {
            errorHandler.handle(error, category: .storage)
            HapticManager.error()
        }
    }

    func applyFilter(_ filter: FilterOption) {
        selectedFilter = filter
        Task { await loadDreams() }
    }

    func applySort(_ sort: SortOption) {
        selectedSort = sort
        Task { await loadDreams() }
    }

    func search(_ text: String) {
        searchText = text
        Task { await loadDreams() }
    }

    var hasDreams: Bool {
        !dreams.isEmpty
    }

    // Statistics for header
    var totalDreamCount: Int {
        dreams.count
    }

    var favoriteCount: Int {
        dreams.filter(\.isFavorite).count
    }

    var thisWeekCount: Int {
        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        return dreams.filter { $0.createdAt >= weekAgo }.count
    }
}
