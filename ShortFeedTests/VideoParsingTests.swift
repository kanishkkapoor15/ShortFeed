import XCTest
@testable import ShortFeed

final class VideoParsingTests: XCTestCase {
    func testDecodePexelsResponseFromFixture() throws {
        let data = try fixtureData(named: "pexels_search_sample")
        let response = try JSONDecoder().decode(PexelsSearchResponse.self, from: data)

        XCTAssertEqual(response.page, 1)
        XCTAssertEqual(response.perPage, 2)
        XCTAssertEqual(response.totalResults, 2)
        XCTAssertEqual(response.videos.count, 2)
        XCTAssertNotNil(response.nextPage)

        let first = response.videos[0]
        XCTAssertEqual(first.id, 1234567)
        XCTAssertEqual(first.duration, 15)
        XCTAssertEqual(first.user.name, "Jane Doe")
        XCTAssertEqual(first.user.url, "https://www.pexels.com/@jane-doe")
        XCTAssertEqual(first.image, "https://images.pexels.com/videos/1234567/free-video-1234567.jpg")
        XCTAssertEqual(first.videoFiles.count, 2)
        XCTAssertEqual(first.videoFiles[0].quality, "hd")
        XCTAssertEqual(first.videoFiles[0].fileType, "video/mp4")
    }

    func testBestStreamURLPrefers720p() throws {
        let data = try fixtureData(named: "pexels_search_sample")
        let response = try JSONDecoder().decode(PexelsSearchResponse.self, from: data)
        let first = response.videos[0]

        // First video has both 720p and 360p mp4 — should pick 720p.
        XCTAssertEqual(first.bestStreamURL?.absoluteString,
                       "https://videos.pexels.com/video-files/1234567/1234567-hd_1280_720_30fps.mp4")
    }

    // MARK: - helpers

    private func fixtureData(named name: String) throws -> Data {
        let bundle = Bundle(for: type(of: self))
        guard let url = bundle.url(forResource: name, withExtension: "json") else {
            throw XCTSkip("Missing fixture \(name).json — add it to the test target's Resources.")
        }
        return try Data(contentsOf: url)
    }
}
