import Foundation

extension String {
    /// Truncate string to max length with ellipsis
    func truncated(to maxLength: Int) -> String {
        if count <= maxLength { return self }
        let endIndex = index(startIndex, offsetBy: maxLength)
        return String(self[..<endIndex]) + "..."
    }

    /// Remove extra whitespace and newlines
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Check for meaningful content
    var isNotEmpty: Bool {
        !trimmed.isEmpty
    }

    /// Word count approximation
    var wordCount: Int {
        let components = trimmed.components(separatedBy: .whitespacesAndNewlines)
        return components.filter { !$0.isEmpty }.count
    }

    /// Extract first N sentences
    func firstSentences(_ count: Int) -> String {
        let pattern = "[^。！？.!?]+[。！？.!?]?"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return self }
        let range = NSRange(startIndex..<endIndex, in: self)
        let matches = regex.matches(in: self, range: range)
        let firstMatches = matches.prefix(count)
        return firstMatches.compactMap { Range($0.range, in: self).map { String(self[$0]) } }.joined()
    }

    /// Estimate reading time in minutes
    var readingTimeMinutes: Int {
        max(1, Int(ceil(Double(wordCount) / 200.0)))
    }

    /// Safe for display - replace empty with placeholder
    var orPlaceholder: String {
        isNotEmpty ? self : "Untitled Dream"
    }
}
