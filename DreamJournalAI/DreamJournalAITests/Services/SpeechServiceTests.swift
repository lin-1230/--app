import XCTest
@testable import DreamJournalAI

final class SpeechServiceTests: XCTestCase {
    func testSpeechErrorDescriptions() {
        XCTAssertFalse(SpeechError.notAuthorized.errorDescription?.isEmpty ?? true)
        XCTAssertFalse(SpeechError.recognitionRequestFailed.errorDescription?.isEmpty ?? true)
        XCTAssertFalse(SpeechError.audioEngineFailed.errorDescription?.isEmpty ?? true)
        XCTAssertFalse(SpeechError.noSpeechDetected.errorDescription?.isEmpty ?? true)
    }

    func testAnalysisStatusDisplayNames() {
        XCTAssertEqual(AnalysisStatus.pending.displayName, "Ready")
        XCTAssertEqual(AnalysisStatus.completed.displayName, "Complete")
        XCTAssertEqual(AnalysisStatus.failed.displayName, "Failed")
    }
}
