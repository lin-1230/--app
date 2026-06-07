import XCTest
@testable import DreamJournalAI

final class AIServiceTests: XCTestCase {
    func testDreamAnalysisPromptFormat() {
        let prompt = DreamAnalysisPrompt.userPrompt(transcript: "I was flying over a purple ocean")
        XCTAssertTrue(prompt.contains("purple ocean"))
        XCTAssertTrue(prompt.contains("Analyze the following dream"))
    }

    func testDreamPolishPromptFormat() {
        let analysis = DreamAnalysisResult(
            title: "Test Dream",
            characters: [],
            locations: [],
            objects: [],
            emotions: [],
            themes: [],
            storySummary: "A test dream",
            sceneDescriptions: [],
            dreamType: "surreal"
        )
        let prompt = DreamPolishPrompt.userPrompt(transcript: "Test", analysis: analysis)
        XCTAssertTrue(prompt.contains("Test"))
    }

    func testExtractJSONFromMarkdown() {
        let markdown = "```json\n{\"title\": \"Test\"}\n```"
        let json = OpenAIService.extractJSON(from: markdown)
        XCTAssertEqual(json, "{\"title\": \"Test\"}")
    }

    func testExtractJSONPlain() {
        let plain = "{\"title\": \"Hello World\"}"
        let json = OpenAIService.extractJSON(from: plain)
        XCTAssertEqual(json, "{\"title\": \"Hello World\"}")
    }
}
