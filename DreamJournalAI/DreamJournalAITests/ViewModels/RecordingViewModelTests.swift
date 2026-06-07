import XCTest
@testable import DreamJournalAI

final class RecordingViewModelTests: XCTestCase {
    func testProcessingStepOrder() {
        let steps = RecordingViewModel.ProcessingStep.allCases
        XCTAssertEqual(steps.first, .none)
        XCTAssertEqual(steps.last, .done)
        XCTAssertTrue(steps.contains(.analyzing))
        XCTAssertTrue(steps.contains(.polishing))
    }

    func testSortOptionAllCases() {
        let allSorts = SortOption.allCases
        XCTAssertEqual(allSorts.count, 4)
        XCTAssertEqual(allSorts.first, .newest)
    }

    func testFilterOptionAllCases() {
        let allFilters = FilterOption.allCases
        XCTAssertTrue(allFilters.contains(.all))
        XCTAssertTrue(allFilters.contains(.favorites))
        XCTAssertTrue(allFilters.contains(.nightmares))
    }
}
