import Foundation
import SwiftUI
import SwiftData
import Observation

@MainActor
@Observable
final class DreamUniverseViewModel {
    private let repository: UniverseRepository
    private let aiService: any AIService
    private let errorHandler = ErrorHandler()

    // Stats
    var totalDreams: Int = 0
    var averageDreamLength: Double = 0

    // Recurring elements
    var recurringCharacters: [(name: String, role: String, count: Int)] = []
    var recurringLocations: [(name: String, count: Int)] = []
    var emotionTrends: [(emotion: String, count: Int)] = []
    var dreamTypeDistribution: [(type: String, count: Int)] = []
    var characterRelationships: [(characterA: String, characterB: String, count: Int)] = []
    var dreamFrequencyByDay: [(dayOfWeek: String, count: Int)] = []

    // AI-generated insight
    var aiInsight: String?
    var isGeneratingInsight = false

    // Time range
    var selectedTimeRange: TimeRange = .month
    var isLoading = false

    enum TimeRange: String, CaseIterable {
        case week = "Week"
        case month = "Month"
        case year = "Year"
        case all = "All Time"

        var days: Int {
            switch self {
            case .week: return 7
            case .month: return 30
            case .year: return 365
            case .all: return 3650
            }
        }
    }

    init(repository: UniverseRepository, aiService: any AIService) {
        self.repository = repository
        self.aiService = aiService
    }

    func loadData() async {
        isLoading = true
        defer { isLoading = false }

        do {
            let days = selectedTimeRange.days

            // Fetch all stats in parallel
            async let characters = repository.fetchCharacterRelationships(days: days)
            async let freq = repository.fetchDreamFrequencyByDayOfWeek(days: days)
            async let avgLength = repository.fetchAverageDreamLength(days: days)

            let (charRels, dayFreq, avgLen) = try await (characters, freq, avgLength)

            characterRelationships = charRels
            dreamFrequencyByDay = dayFreq
            averageDreamLength = avgLen
        } catch {
            errorHandler.handle(error, category: .storage)
        }
    }

    func loadRecurringData() async {
        // This uses DreamRepository for the aggregation queries
        // We'll use the modelContext directly
        // Note: The DreamRepository methods need to be called from the Timeline ViewModel side
        // For universe, we compute from the raw data
        await loadData()
    }

    func generateAIInsight() async {
        isGeneratingInsight = true
        defer { isGeneratingInsight = false }

        do {
            let snapshot = try await repository.buildRecurringDataSnapshot(days: selectedTimeRange.days)
            totalDreams = snapshot.totalDreams

            // Populate aggregated data
            recurringCharacters = snapshot.characterFrequency
                .sorted { $0.value > $1.value }
                .prefix(10)
                .map { (name: $0.key, role: "unknown", count: $0.value) }

            recurringLocations = snapshot.locationFrequency
                .sorted { $0.value > $1.value }
                .prefix(10)
                .map { (name: $0.key, count: $0.value) }

            emotionTrends = snapshot.emotionFrequency
                .sorted { $0.value > $1.value }
                .map { (emotion: $0.key, count: $0.value) }

            dreamTypeDistribution = [] // Populated via DreamRepository

            // Generate AI insight
            aiInsight = try await aiService.generateUniverseInsights(
                recurringElements: snapshot
            )
        } catch {
            errorHandler.handle(error, category: .aiService)
        }
    }

    func changeTimeRange(_ range: TimeRange) {
        selectedTimeRange = range
        Task {
            await loadData()
            await generateAIInsight()
        }
    }
}
