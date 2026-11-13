import XCTest
@testable import TripTrack

final class TripReplayRateTests: XCTestCase {
    func testReplayRateLadderIncludesFastFilmingSteps() {
        XCTAssertEqual(TripReplayEngine.rateLadder, [1, 1.5, 2, 3, 5, 20, 100])
    }
}
