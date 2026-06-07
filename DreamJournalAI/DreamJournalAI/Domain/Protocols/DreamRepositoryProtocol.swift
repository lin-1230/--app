import Foundation

/// Repository protocol for dream data access
protocol DreamRepositoryProtocol: Sendable {
    // CRUD
    func fetchDream(by id: UUID) async throws -> Dream?
    func fetchAllDreams(sortBy: SortOption, filter: FilterOption, searchText: String) async throws -> [Dream]
    func saveDream(_ dream: Dream) async throws
    func deleteDream(_ dream: Dream) async throws
    func toggleFavorite(_ dream: Dream) async throws

    // Universe queries
    func fetchRecurringCharacters(minOccurrences: Int, days: Int) async throws -> [(name: String, role: String, count: Int)]
    func fetchRecurringLocations(minOccurrences: Int, days: Int) async throws -> [(name: String, count: Int)]
    func fetchEmotionTrends(days: Int) async throws -> [(emotion: String, count: Int)]
    func fetchDreamTypeDistribution(days: Int) async throws -> [(type: String, count: Int)]
    func fetchDreamCount(days: Int) async throws -> Int
}
