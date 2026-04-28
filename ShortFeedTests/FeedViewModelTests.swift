import XCTest
@testable import ShortFeed

@MainActor
final class FeedViewModelTests: XCTestCase {
    func testBootstrapPopulatesFeedAndDeduplicates() async throws {
        let mock = MockPexelsService()
        // Page 1 and page 2 share id 1 — must be deduped.
        mock.responses = [
            PexelsSearchResponse(page: 1, perPage: 2, totalResults: 4,
                                 videos: [makeVideo(id: 1), makeVideo(id: 2)],
                                 nextPage: "page2"),
            PexelsSearchResponse(page: 2, perPage: 2, totalResults: 4,
                                 videos: [makeVideo(id: 1), makeVideo(id: 3)],
                                 nextPage: "page3"),
            PexelsSearchResponse(page: 3, perPage: 2, totalResults: 4,
                                 videos: [makeVideo(id: 4)],
                                 nextPage: nil)
        ]

        let defaults = UserDefaults(suiteName: "ShortFeedTests.FeedVM")!
        defaults.removePersistentDomain(forName: "ShortFeedTests.FeedVM")
        let persistence = PersistenceService(defaults: defaults)

        let vm = FeedViewModel(service: mock, persistence: persistence)
        await vm.bootstrap()

        XCTAssertGreaterThan(vm.videos.count, 0)
        XCTAssertEqual(Set(vm.videos.map(\.id)).count, vm.videos.count, "no duplicate ids")
        XCTAssertEqual(vm.videos.map(\.id).sorted(), [1, 2, 3, 4])
        XCTAssertEqual(mock.callCount, 3, "should fetch all 3 initial pages")
    }

    func testLikeToggleReflectsInViewModel() async {
        let defaults = UserDefaults(suiteName: "ShortFeedTests.FeedVMLikes")!
        defaults.removePersistentDomain(forName: "ShortFeedTests.FeedVMLikes")
        let persistence = PersistenceService(defaults: defaults)

        let mock = MockPexelsService()
        mock.responses = [
            PexelsSearchResponse(page: 1, perPage: 1, totalResults: 1,
                                 videos: [makeVideo(id: 100)], nextPage: nil)
        ]

        let vm = FeedViewModel(service: mock, persistence: persistence, initialPageCap: 1)
        await vm.bootstrap()

        let video = vm.videos.first!
        XCTAssertFalse(vm.isLiked(video))
        vm.toggleLike(video)

        // Allow Combine sink to deliver on main.
        await Task.yield()
        XCTAssertTrue(vm.isLiked(video))
    }
}

// MARK: - Helpers

private final class MockPexelsService: PexelsServiceProtocol {
    var responses: [PexelsSearchResponse] = []
    private(set) var callCount = 0

    func searchVideos(query: String, page: Int, perPage: Int) async throws -> PexelsSearchResponse {
        callCount += 1
        let idx = page - 1
        guard responses.indices.contains(idx) else {
            return PexelsSearchResponse(page: page, perPage: perPage, totalResults: 0,
                                        videos: [], nextPage: nil)
        }
        return responses[idx]
    }
}

private func makeVideo(id: Int) -> Video {
    Video(
        id: id,
        url: "https://www.pexels.com/video/\(id)/",
        duration: 10,
        image: "https://example.com/\(id).jpg",
        user: VideoUser(id: id, name: "user\(id)", url: "https://www.pexels.com/@user\(id)"),
        videoFiles: [
            VideoFile(id: id, quality: "hd", fileType: "video/mp4",
                      link: "https://example.com/\(id).mp4", width: 1280, height: 720)
        ]
    )
}
