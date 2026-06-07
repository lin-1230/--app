import Foundation
import SwiftData

/// Repository for dream universe analytics - computes recurring patterns across dreams
@MainActor
final class UniverseRepository {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    /// Get character co-occurrence matrix (which characters appear together in the same dream)
    func fetchCharacterRelationships(days: Int) throws -> [(characterA: String, characterB: String, count: Int)] {
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        var descriptor = FetchDescriptor<Dream>(
            predicate: #Predicate { $0.createdAt >= cutoffDate }
        )
        let dreams = try modelContext.fetch(descriptor)

        var relationships: [String: Int] = [:]
        for dream in dreams {
            let names = dream.characterNames
            guard names.count >= 2 else { continue }

            for i in 0..<(names.count - 1) {
                for j in (i + 1)..<names.count {
                    let pair = [names[i], names[j]].sorted().joined(separator: "|||")
                    relationships[pair, default: 0] += 1
                }
            }
        }

        return relationships
            .filter { $0.value >= 1 }
            .map { entry -> (String, String, Int) in
                let parts = entry.key.components(separatedBy: "|||")
                return (parts[0], parts[1], entry.value)
            }
            .sorted { $0.count > $1.count }
    }

    /// Get dream frequency by day of week
    func fetchDreamFrequencyByDayOfWeek(days: Int) throws -> [(dayOfWeek: String, count: Int)] {
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        var descriptor = FetchDescriptor<Dream>(
            predicate: #Predicate { $0.createdAt >= cutoffDate }
        )
        let dreams = try modelContext.fetch(descriptor)

        var dayCounts: [String: Int] = [:]
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE"

        for dream in dreams {
            let day = formatter.string(from: dream.createdAt)
            dayCounts[day, default: 0] += 1
        }

        let orderedDays = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
        return orderedDays.compactMap { day in
            if let count = dayCounts[day] {
                return (dayOfWeek: day, count: count)
            }
            return nil
        }
    }

    /// Get the most recent dreams for timeline display
    func fetchRecentDreams(limit: Int = 10) throws -> [Dream] {
        var descriptor = FetchDescriptor<Dream>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        descriptor.fetchLimit = limit
        return try modelContext.fetch(descriptor)
    }

    /// Calculate average dream length (in characters) over time
    func fetchAverageDreamLength(days: Int) throws -> Double {
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        var descriptor = FetchDescriptor<Dream>(
            predicate: #Predicate { $0.createdAt >= cutoffDate }
        )
        let dreams = try modelContext.fetch(descriptor)

        guard !dreams.isEmpty else { return 0 }
        let totalLength = dreams.reduce(0) { $0 + $1.rawTranscript.count }
        return Double(totalLength) / Double(dreams.count)
    }

    /// Build complete recurring data snapshot for AI universe insight generation
    func buildRecurringDataSnapshot(days: Int = 30) throws -> UniverseRecurringData {
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        var descriptor = FetchDescriptor<Dream>(
            predicate: #Predicate { $0.createdAt >= cutoffDate }
        )
        let dreams = try modelContext.fetch(descriptor)

        var characterFrequency: [String: Int] = [:]
        var locationFrequency: [String: Int] = [:]
        var themeFrequency: [String: Int] = [:]
        var emotionFrequency: [String: Int] = [:]

        for dream in dreams {
            for name in dream.characterNames {
                characterFrequency[name, default: 0] += 1
            }
            for name in dream.locationNames {
                locationFrequency[name, default: 0] += 1
            }
            for theme in dream.themes {
                themeFrequency[theme, default: 0] += 1
            }
            for emotion in dream.emotionNames {
                emotionFrequency[emotion, default: 0] += 1
            }
        }

        let formatter = DateFormatter()
        formatter.dateStyle = .medium

        return UniverseRecurringData(
            characterFrequency: characterFrequency,
            locationFrequency: locationFrequency,
            themeFrequency: themeFrequency,
            emotionFrequency: emotionFrequency,
            totalDreams: dreams.count,
            dateRange: "\(formatter.string(from: cutoffDate)) - \(formatter.string(from: Date()))"
        )
    }
}
