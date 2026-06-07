import Foundation
import SwiftData

@MainActor
final class DreamRepository {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func fetchDream(by id: UUID) throws -> Dream? {
        var descriptor = FetchDescriptor<Dream>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    func fetchAllDreams(
        sortBy: SortOption = .newest,
        filter: FilterOption = .all,
        searchText: String = ""
    ) throws -> [Dream] {
        var descriptor = FetchDescriptor<Dream>()

        // Apply filter predicate
        descriptor.predicate = buildPredicate(filter: filter, searchText: searchText)

        // Apply sort
        descriptor.sortBy = [sortBy.sortDescriptor]

        return try modelContext.fetch(descriptor)
    }

    func saveDream(_ dream: Dream) throws {
        dream.updatedAt = Date()
        modelContext.insert(dream)
        try modelContext.save()
    }

    func deleteDream(_ dream: Dream) throws {
        modelContext.delete(dream)
        try modelContext.save()
    }

    func toggleFavorite(_ dream: Dream) throws {
        dream.isFavorite.toggle()
        dream.updatedAt = Date()
        try modelContext.save()
    }

    // MARK: - Universe Queries

    func fetchRecurringCharacters(minOccurrences: Int, days: Int) throws -> [(name: String, role: String, count: Int)] {
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        var descriptor = FetchDescriptor<Dream>(
            predicate: #Predicate { $0.createdAt >= cutoffDate }
        )
        let dreams = try modelContext.fetch(descriptor)

        var characterCounts: [String: (count: Int, role: String)] = [:]
        for dream in dreams {
            for (index, name) in dream.characterNames.enumerated() {
                let role = dream.characterRoles[safe: index] ?? "unknown"
                if var existing = characterCounts[name] {
                    characterCounts[name] = (existing.count + 1, role)
                } else {
                    characterCounts[name] = (1, role)
                }
            }
        }

        return characterCounts
            .filter { $0.value.count >= minOccurrences }
            .map { (name: $0.key, role: $0.value.role, count: $0.value.count) }
            .sorted { $0.count > $1.count }
    }

    func fetchRecurringLocations(minOccurrences: Int, days: Int) throws -> [(name: String, count: Int)] {
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        var descriptor = FetchDescriptor<Dream>(
            predicate: #Predicate { $0.createdAt >= cutoffDate }
        )
        let dreams = try modelContext.fetch(descriptor)

        var locationCounts: [String: Int] = [:]
        for dream in dreams {
            for name in dream.locationNames {
                locationCounts[name, default: 0] += 1
            }
        }

        return locationCounts
            .filter { $0.value >= minOccurrences }
            .map { (name: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }
    }

    func fetchEmotionTrends(days: Int) throws -> [(emotion: String, count: Int)] {
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        var descriptor = FetchDescriptor<Dream>(
            predicate: #Predicate { $0.createdAt >= cutoffDate }
        )
        let dreams = try modelContext.fetch(descriptor)

        var emotionCounts: [String: Int] = [:]
        for dream in dreams {
            for name in dream.emotionNames {
                emotionCounts[name, default: 0] += 1
            }
        }

        return emotionCounts
            .map { (emotion: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }
    }

    func fetchDreamTypeDistribution(days: Int) throws -> [(type: String, count: Int)] {
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        var descriptor = FetchDescriptor<Dream>(
            predicate: #Predicate { $0.createdAt >= cutoffDate }
        )
        let dreams = try modelContext.fetch(descriptor)

        var typeCounts: [String: Int] = [:]
        for dream in dreams {
            typeCounts[dream.dreamType, default: 0] += 1
        }

        return typeCounts
            .map { (type: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }
    }

    func fetchDreamCount(days: Int) throws -> Int {
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        var descriptor = FetchDescriptor<Dream>(
            predicate: #Predicate { $0.createdAt >= cutoffDate }
        )
        return try modelContext.fetchCount(descriptor)
    }

    // MARK: - Private Helpers

    private func buildPredicate(filter: FilterOption, searchText: String) -> Predicate<Dream>? {
        let searchPredicate: Predicate<Dream>? = searchText.isNotEmpty
            ? #Predicate { $0.title.localizedStandardContains(searchText) || $0.rawTranscript.localizedStandardContains(searchText) }
            : nil

        let filterPredicate: Predicate<Dream>?
        switch filter {
        case .all:
            filterPredicate = nil
        case .favorites:
            filterPredicate = #Predicate { $0.isFavorite == true }
        case .nightmares:
            filterPredicate = #Predicate { $0.dreamType == "nightmare" }
        case .lucid:
            filterPredicate = #Predicate { $0.dreamType == "lucid" }
        case .recurring:
            filterPredicate = #Predicate { $0.dreamType == "recurring" }
        case .withImages:
            filterPredicate = #Predicate { $0.imageData != nil || $0.imageURL != nil }
        case .lastWeek:
            let cutoff = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
            filterPredicate = #Predicate { $0.createdAt >= cutoff }
        case .lastMonth:
            let cutoff = Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
            filterPredicate = #Predicate { $0.createdAt >= cutoff }
        }

        if let search = searchPredicate, let filter = filterPredicate {
            return search
        }
        return searchPredicate ?? filterPredicate
    }
}
