import SwiftData
import Foundation

extension ModelContainer {
    /// Configure and create the shared ModelContainer for the app
    @MainActor
    static func setup() throws -> ModelContainer {
        let schema = Schema([
            Dream.self,
            DreamCharacterRef.self,
            DreamLocationRef.self,
        ])

        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true,
            cloudKitDatabase: .none
        )

        do {
            return try ModelContainer(
                for: schema,
                configurations: [modelConfiguration]
            )
        } catch {
            // If schema changed (new fields added), delete old store and retry
            print("⚠️ [SwiftData] Schema mismatch, recreating database...")
            let storeURL = URL.applicationSupportDirectory
                .appendingPathComponent("default.store")
            try? FileManager.default.removeItem(at: storeURL)
            // Also remove related files (wal, shm)
            try? FileManager.default.removeItem(at: storeURL.appendingPathExtension("wal"))
            try? FileManager.default.removeItem(at: storeURL.appendingPathExtension("shm"))

            return try ModelContainer(
                for: schema,
                configurations: [modelConfiguration]
            )
        }
    }

    /// In-memory container for previews
    @MainActor
    static var preview: ModelContainer {
        let schema = Schema([
            Dream.self,
            DreamCharacterRef.self,
            DreamLocationRef.self,
        ])

        let config = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: true
        )

        do {
            let container = try ModelContainer(for: schema, configurations: [config])
            // Insert sample data
            let sampleDreams = Dream.sampleDreams
            for dream in sampleDreams {
                container.mainContext.insert(dream)
            }
            return container
        } catch {
            fatalError("Failed to create preview container: \(error)")
        }
    }
}

// MARK: - Sample Data for Previews

extension Dream {
    static var sampleDreams: [Dream] {
        [
            Dream(
                id: UUID(),
                createdAt: Date().addingTimeInterval(-86400 * 2),
                rawTranscript: "I was flying over a vast ocean, the water below was purple and shimmering. Suddenly, I saw a whale with wings soaring alongside me.",
                polishedStory: "The purple ocean stretched endlessly beneath me, its surface rippling with an otherworldly luminescence. As I soared through the twilight sky, a magnificent winged whale emerged from the depths, its iridescent fins catching the starlight as it matched my flight path.",
                title: "The Winged Whale",
                storySummary: "A dream of flying over a purple ocean alongside a winged whale.",
                sceneDescriptions: ["Vast purple ocean", "Flying through twilight sky", "Winged whale emerging from water"],
                imagePrompt: "Dreamlike fantasy scene, person flying over a purple bioluminescent ocean, winged whale soaring alongside, twilight sky with stars, cinematic lighting, surreal atmosphere",
                negativePrompt: "ugly, deformed, blurry, low quality",
                characterNames: ["Winged Whale"],
                characterRoles: ["fictional"],
                locationNames: ["Purple Ocean", "Twilight Sky"],
                objectNames: ["Wings", "Stars"],
                emotionNames: ["Awe", "Freedom"],
                themes: ["Flying", "Ocean", "Freedom"],
                dreamType: "surreal",
                isFavorite: true,
                analysisStatus: .completed
            ),
            Dream(
                id: UUID(),
                createdAt: Date().addingTimeInterval(-86400),
                rawTranscript: "I was back in my childhood home, but all the rooms were different. My grandmother was there, but she was young again. We were baking cookies and the kitchen was filled with golden light.",
                polishedStory: "The familiar door of my childhood home opened onto a world transformed. Each room had shifted, yet felt intimately known. In the kitchen, bathed in honey-colored light that seemed to pour from nowhere and everywhere, my grandmother stood young and radiant, her hands dusted with flour as she shaped cookies on the old wooden counter.",
                title: "Grandmother's Kitchen",
                storySummary: "Revisiting a transformed childhood home where the dreamer's young grandmother bakes cookies in golden light.",
                sceneDescriptions: ["Childhood home with changed rooms", "Golden-lit kitchen", "Grandmother baking cookies"],
                imagePrompt: "Warm golden kitchen lighting, young grandmother baking cookies, nostalgic atmosphere, flour dust floating in sunlight, warm color palette, cinematic composition",
                negativePrompt: "dark, scary, modern, cold",
                characterNames: ["Grandmother"],
                characterRoles: ["family"],
                locationNames: ["Childhood Home", "Kitchen"],
                objectNames: ["Cookies", "Flour", "Wooden Counter", "Golden Light"],
                emotionNames: ["Warmth", "Nostalgia", "Love"],
                themes: ["Family", "Nostalgia", "Home"],
                dreamType: "romantic",
                isFavorite: false,
                analysisStatus: .completed
            ),
            Dream(
                id: UUID(),
                createdAt: Date().addingTimeInterval(-3600 * 5),
                rawTranscript: "I was in a labyrinth made of bookshelves. The books whispered as I walked past them. I was searching for something important but I couldn't remember what.",
                polishedStory: "Towering bookshelves formed corridors that stretched into infinity, their wooden frames creaking softly with the weight of countless volumes. As I walked, the books murmured in hushed tones, their pages rustling with secrets just beyond comprehension. Somewhere in this literary maze lay the answer I desperately sought, though its nature eluded me.",
                title: "The Whispering Library",
                storySummary: "Lost in an infinite library-labyrinth where books whisper secrets.",
                sceneDescriptions: ["Infinite bookshelf labyrinth", "Whispering books", "Searching through corridors"],
                imagePrompt: "Endless library labyrinth, towering antique bookshelves, mysterious atmosphere, dust particles in dim light, gothic architecture, cinematic wide shot, dark academic aesthetic",
                negativePrompt: "bright, cheerful, modern, empty",
                characterNames: [],
                characterRoles: [],
                locationNames: ["Library Labyrinth"],
                objectNames: ["Bookshelves", "Books", "Dust"],
                emotionNames: ["Curiosity", "Anxiety", "Wonder"],
                themes: ["Searching", "Knowledge", "Mystery"],
                dreamType: "mystery",
                isFavorite: false,
                analysisStatus: .completed
            )
        ]
    }
}
