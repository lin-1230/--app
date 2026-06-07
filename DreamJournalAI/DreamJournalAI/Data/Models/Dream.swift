import Foundation
import SwiftData

@Model
final class Dream {
    // MARK: - Identity
    @Attribute(.unique) var id: UUID

    // MARK: - Timestamps
    var createdAt: Date
    var updatedAt: Date

    // MARK: - Core Content
    @Attribute(.allowsCloudEncryption) var rawTranscript: String
    @Attribute(.allowsCloudEncryption) var cleanedTranscript: String
    @Attribute(.allowsCloudEncryption) var polishedStory: String

    // MARK: - AI Extraction
    var title: String
    var storySummary: String

    // MARK: - Analysis Results (stored as JSON-encoded arrays for SwiftData)
    /// JSON-encoded [String] for scene descriptions
    private var _sceneDescriptions: String = "[]"

    /// JSON-encoded [String] for character names
    private var _characterNames: String = "[]"

    /// JSON-encoded [String] for character roles (parallel array to _characterNames)
    private var _characterRoles: String = "[]"

    /// JSON-encoded [String] for location names
    private var _locationNames: String = "[]"

    /// JSON-encoded [String] for object names
    private var _objectNames: String = "[]"

    /// JSON-encoded [String] for emotion names
    private var _emotionNames: String = "[]"

    /// JSON-encoded [String] for themes
    private var _themes: String = "[]"

    // MARK: - Image Generation
    var imagePrompt: String
    var negativePrompt: String
    @Attribute(.externalStorage) var imageData: Data?
    var imageURL: String?

    // MARK: - Metadata
    var dreamType: String  // nightmare, adventure, surreal, romantic, mystery, recurring, lucid, other
    var aiProvider: String // which AI processed this dream (empty = raw text only)
    var isFavorite: Bool
    var analysisStatusRaw: String  // Store AnalysisStatus rawValue

    // MARK: - Relationships
    @Relationship(deleteRule: .cascade)
    var characters: [DreamCharacterRef] = []

    @Relationship(deleteRule: .cascade)
    var locations: [DreamLocationRef] = []

    // MARK: - Computed Properties

    var sceneDescriptions: [String] {
        get { Self.decodeJSONArray(_sceneDescriptions) }
        set { _sceneDescriptions = Self.encodeJSONArray(newValue) }
    }

    var characterNames: [String] {
        get { Self.decodeJSONArray(_characterNames) }
        set {
            _characterNames = Self.encodeJSONArray(newValue)
            // Keep character refs in sync
            syncCharacterRefs()
        }
    }

    var characterRoles: [String] {
        get { Self.decodeJSONArray(_characterRoles) }
        set { _characterRoles = Self.encodeJSONArray(newValue) }
    }

    var locationNames: [String] {
        get { Self.decodeJSONArray(_locationNames) }
        set {
            _locationNames = Self.encodeJSONArray(newValue)
            syncLocationRefs()
        }
    }

    var objectNames: [String] {
        get { Self.decodeJSONArray(_objectNames) }
        set { _objectNames = Self.encodeJSONArray(newValue) }
    }

    var emotionNames: [String] {
        get { Self.decodeJSONArray(_emotionNames) }
        set { _emotionNames = Self.encodeJSONArray(newValue) }
    }

    var themes: [String] {
        get { Self.decodeJSONArray(_themes) }
        set { _themes = Self.encodeJSONArray(newValue) }
    }

    var analysisStatus: AnalysisStatus {
        get { AnalysisStatus(rawValue: analysisStatusRaw) ?? .pending }
        set { analysisStatusRaw = newValue.rawValue }
    }

    // MARK: - Initialization

    init(
        id: UUID = UUID(),
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        rawTranscript: String = "",
        cleanedTranscript: String = "",
        polishedStory: String = "",
        title: String = "Untitled Dream",
        storySummary: String = "",
        sceneDescriptions: [String] = [],
        imagePrompt: String = "",
        negativePrompt: String = "",
        imageData: Data? = nil,
        imageURL: String? = nil,
        characterNames: [String] = [],
        characterRoles: [String] = [],
        locationNames: [String] = [],
        objectNames: [String] = [],
        emotionNames: [String] = [],
        themes: [String] = [],
        dreamType: String = "other",
        aiProvider: String = "",
        isFavorite: Bool = false,
        analysisStatus: AnalysisStatus = .pending
    ) {
        self.id = id
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.rawTranscript = rawTranscript
        self.cleanedTranscript = cleanedTranscript
        self.polishedStory = polishedStory
        self.title = title
        self.storySummary = storySummary
        self._sceneDescriptions = Self.encodeJSONArray(sceneDescriptions)
        self.imagePrompt = imagePrompt
        self.negativePrompt = negativePrompt
        self.imageData = imageData
        self.imageURL = imageURL
        self._characterNames = Self.encodeJSONArray(characterNames)
        self._characterRoles = Self.encodeJSONArray(characterRoles)
        self._locationNames = Self.encodeJSONArray(locationNames)
        self._objectNames = Self.encodeJSONArray(objectNames)
        self._emotionNames = Self.encodeJSONArray(emotionNames)
        self._themes = Self.encodeJSONArray(themes)
        self.dreamType = dreamType
        self.aiProvider = aiProvider
        self.isFavorite = isFavorite
        self.analysisStatusRaw = analysisStatus.rawValue
    }

    // MARK: - Sync Helpers

    private func syncCharacterRefs() {
        // Remove refs not in current names
        characters.removeAll { ref in !characterNames.contains(ref.name) }
        // Add new refs
        for (index, name) in characterNames.enumerated() {
            if !characters.contains(where: { $0.name == name }) {
                let role = characterRoles[safe: index] ?? "unknown"
                let ref = DreamCharacterRef(name: name, role: role)
                ref.dream = self
                characters.append(ref)
            }
        }
    }

    private func syncLocationRefs() {
        locations.removeAll { ref in !locationNames.contains(ref.name) }
        for name in locationNames {
            if !locations.contains(where: { $0.name == name }) {
                let ref = DreamLocationRef(name: name)
                ref.dream = self
                locations.append(ref)
            }
        }
    }

    // MARK: - JSON Encoding Helpers

    static func encodeJSONArray(_ array: [String]) -> String {
        guard let data = try? JSONEncoder().encode(array),
              let json = String(data: data, encoding: .utf8) else {
            return "[]"
        }
        return json
    }

    static func decodeJSONArray(_ json: String) -> [String] {
        guard let data = json.data(using: .utf8),
              let array = try? JSONDecoder().decode([String].self, from: data) else {
            return []
        }
        return array
    }
    // MARK: - AI Detection

    var wasAIProcessed: Bool { aiProvider.isNotEmpty }
    var aiProviderIcon: String {
        if aiProvider == "Anthropic" { return "cpu" }
        if aiProvider == "Google Gemini" { return "sparkles" }
        if aiProvider == "DeepSeek" { return "chart.bar.doc.horizontal.fill" }
        return "brain.head.profile"
    }
}

// MARK: - Analysis Status Enum

enum AnalysisStatus: String, Codable, CaseIterable {
    case pending = "pending"
    case transcribing = "transcribing"
    case transcribed = "transcribed"
    case analyzing = "analyzing"
    case analyzed = "analyzed"
    case polishing = "polishing"
    case polished = "polished"
    case generatingPrompts = "generating_prompts"
    case promptsReady = "prompts_ready"
    case generatingImage = "generating_image"
    case completed = "completed"
    case failed = "failed"

    var displayName: String {
        switch self {
        case .pending: return "Ready"
        case .transcribing: return "Transcribing..."
        case .transcribed: return "Transcribed"
        case .analyzing: return "Analyzing dream..."
        case .analyzed: return "Analysis done"
        case .polishing: return "Polishing story..."
        case .polished: return "Story ready"
        case .generatingPrompts: return "Creating prompts..."
        case .promptsReady: return "Prompts ready"
        case .generatingImage: return "Generating image..."
        case .completed: return "Complete"
        case .failed: return "Failed"
        }
    }

    var icon: String {
        switch self {
        case .pending: return "circle"
        case .transcribing: return "waveform"
        case .transcribed: return "text.bubble"
        case .analyzing: return "brain"
        case .analyzed: return "brain.head.profile"
        case .polishing: return "pencil.and.outline"
        case .polished: return "text.book.closed"
        case .generatingPrompts: return "sparkles"
        case .promptsReady: return "sparkles.rectangle.stack"
        case .generatingImage: return "photo.artframe"
        case .completed: return "checkmark.circle.fill"
        case .failed: return "exclamationmark.circle"
        }
    }

    var isInProgress: Bool {
        switch self {
        case .transcribing, .analyzing, .polishing, .generatingPrompts, .generatingImage:
            return true
        default:
            return false
        }
    }
}

// MARK: - Sort & Filter Options

enum SortOption: String, CaseIterable {
    case newest = "Newest First"
    case oldest = "Oldest First"
    case title = "By Title"
    case favorite = "Favorites First"

    var sortDescriptor: SortDescriptor<Dream> {
        switch self {
        case .newest:
            return SortDescriptor(\.createdAt, order: .reverse)
        case .oldest:
            return SortDescriptor(\.createdAt, order: .forward)
        case .title:
            return SortDescriptor(\.title, order: .forward)
        case .favorite:
            // SortDescriptor doesn't support Bool; sort by title as fallback
            return SortDescriptor(\.title, order: .forward)
        }
    }
}

enum FilterOption: String, CaseIterable {
    case all = "All Dreams"
    case favorites = "Favorites"
    case nightmares = "Nightmares"
    case lucid = "Lucid Dreams"
    case recurring = "Recurring"
    case withImages = "With Images"
    case lastWeek = "Past Week"
    case lastMonth = "Past Month"
}
