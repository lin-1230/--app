import XCTest
@testable import DreamJournalAI

final class DreamRepositoryTests: XCTestCase {
    func testDreamModelInitialization() {
        let dream = Dream(
            id: UUID(),
            rawTranscript: "I dreamed about flying",
            title: "Flying Dream",
            characterNames: ["Bird", "Pilot"],
            characterRoles: ["animal", "stranger"],
            locationNames: ["Sky", "Airport"],
            emotionNames: ["Freedom", "Excitement"],
            dreamType: "adventure"
        )

        XCTAssertEqual(dream.title, "Flying Dream")
        XCTAssertEqual(dream.characterNames.count, 2)
        XCTAssertEqual(dream.characterNames[0], "Bird")
        XCTAssertEqual(dream.characterRoles[1], "stranger")
        XCTAssertEqual(dream.emotionNames, ["Freedom", "Excitement"])
        XCTAssertEqual(dream.analysisStatus, .pending)
    }

    func testDreamJSONArrayEncoding() {
        let array = ["one", "two", "three"]
        let encoded = Dream.encodeJSONArray(array)
        let decoded = Dream.decodeJSONArray(encoded)
        XCTAssertEqual(array, decoded)
    }

    func testDreamJSONArrayEmpty() {
        let encoded = Dream.encodeJSONArray([])
        let decoded = Dream.decodeJSONArray(encoded)
        XCTAssertTrue(decoded.isEmpty)
    }

    func testStringExtensions() {
        XCTAssertEqual("Hello World".truncated(to: 5), "Hello...")
        XCTAssertEqual("Hi".truncated(to: 10), "Hi")
        XCTAssertEqual("".orPlaceholder, "Untitled Dream")
        XCTAssertEqual("My Dream".orPlaceholder, "My Dream")
    }

    func testDateExtensions() {
        let now = Date()
        XCTAssertTrue(now.isToday)
        XCTAssertFalse(now.daysAgo > 0)
    }

    func testArrayExtensions() {
        let arr = ["a", "b", "c"]
        XCTAssertEqual(arr[safe: 0], "a")
        XCTAssertNil(arr[safe: 10])

        let freq = ["a", "b", "a", "b", "a"].frequencyMap
        XCTAssertEqual(freq["a"], 3)
        XCTAssertEqual(freq["b"], 2)
    }
}
