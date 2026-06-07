import Foundation

extension Array {
    /// Safe indexed access
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }

    /// Group by key
    func grouped<T: Hashable>(by keyPath: KeyPath<Element, T>) -> [T: [Element]] {
        Dictionary(grouping: self, by: { $0[keyPath: keyPath] })
    }
}

extension Array where Element: Hashable {
    /// Count occurrences of each element
    var frequencyMap: [Element: Int] {
        reduce(into: [:]) { counts, element in
            counts[element, default: 0] += 1
        }
    }

    /// Most frequent elements sorted by count descending
    func mostFrequent(limit: Int = 10) -> [(element: Element, count: Int)] {
        frequencyMap
            .sorted { $0.value > $1.value }
            .prefix(limit)
            .map { ($0.key, $0.value) }
    }
}
