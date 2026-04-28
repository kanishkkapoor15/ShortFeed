import XCTest
@testable import ShortFeed

final class LikePersistenceTests: XCTestCase {
    private var defaults: UserDefaults!
    private let suiteName = "ShortFeedTests.LikePersistence"

    override func setUp() {
        super.setUp()
        UserDefaults().removePersistentDomain(forName: suiteName)
        defaults = UserDefaults(suiteName: suiteName)!
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        super.tearDown()
    }

    func testToggleLikeTwiceLeavesUnliked() {
        let svc = PersistenceService(defaults: defaults)
        XCTAssertFalse(svc.isLiked(42))

        svc.toggleLike(42)
        XCTAssertTrue(svc.isLiked(42))

        svc.toggleLike(42)
        XCTAssertFalse(svc.isLiked(42), "Toggling twice should leave the video un-liked")
    }

    func testLikedIDsPersistAcrossInstances() {
        let svc1 = PersistenceService(defaults: defaults)
        svc1.toggleLike(7)
        svc1.toggleLike(99)
        XCTAssertEqual(svc1.likedIDs(), [7, 99])

        let svc2 = PersistenceService(defaults: defaults)
        XCTAssertEqual(svc2.likedIDs(), [7, 99],
                       "A new service instance should hydrate from UserDefaults")
    }

    func testStorageKeyMatchesSpec() {
        let svc = PersistenceService(defaults: defaults)
        svc.toggleLike(1)
        XCTAssertNotNil(defaults.array(forKey: "liked_video_ids"),
                        "Likes must be stored under the documented key 'liked_video_ids'")
    }
}
