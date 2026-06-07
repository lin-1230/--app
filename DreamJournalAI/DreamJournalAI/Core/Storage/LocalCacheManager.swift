import Foundation

/// Simple file-based cache for images and AI responses
final class LocalCacheManager: @unchecked Sendable {
    private let fileManager = FileManager.default
    private let cacheDirectory: URL

    init() {
        let cachesDir = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first!
        self.cacheDirectory = cachesDir.appendingPathComponent("com.dreamjournal.cache")
        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    }

    func cacheImage(_ data: Data, for dreamID: UUID) throws {
        let url = cacheDirectory.appendingPathComponent("\(dreamID.uuidString)_image.jpg")
        try data.write(to: url)
    }

    func getCachedImage(for dreamID: UUID) -> Data? {
        let url = cacheDirectory.appendingPathComponent("\(dreamID.uuidString)_image.jpg")
        return try? Data(contentsOf: url)
    }

    func removeCachedImage(for dreamID: UUID) {
        let url = cacheDirectory.appendingPathComponent("\(dreamID.uuidString)_image.jpg")
        try? fileManager.removeItem(at: url)
    }

    func clearCache() {
        try? fileManager.removeItem(at: cacheDirectory)
        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    }

    var cacheSize: Int64 {
        guard let contents = try? fileManager.contentsOfDirectory(
            at: cacheDirectory,
            includingPropertiesForKeys: [.fileSizeKey]
        ) else { return 0 }

        return contents.reduce(0) { total, url in
            let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            return total + Int64(size)
        }
    }
}
