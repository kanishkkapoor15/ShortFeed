import Foundation

struct Video: Codable, Identifiable, Hashable {
    let id: Int
    let url: String
    let duration: Int
    let image: String
    let user: VideoUser
    let videoFiles: [VideoFile]

    enum CodingKeys: String, CodingKey {
        case id, url, duration, image, user
        case videoFiles = "video_files"
    }

    var caption: String {
        "Shot by \(user.name) · \(duration)s"
    }

    /// Best file to stream: prefer mp4 closest to 720p (cheap on cellular, looks good),
    /// then any hd mp4, then sd mp4, then any mp4, then anything.
    var bestStreamURL: URL? {
        let mp4s = videoFiles.filter { $0.fileType.lowercased().contains("mp4") }
        let near720 = mp4s
            .filter { $0.height != nil }
            .min(by: { abs(($0.height ?? 0) - 720) < abs(($1.height ?? 0) - 720) })
        let preferred = near720
            ?? mp4s.first(where: { ($0.quality ?? "").lowercased() == "hd" })
            ?? mp4s.first(where: { ($0.quality ?? "").lowercased() == "sd" })
            ?? mp4s.first
            ?? videoFiles.first
        guard let link = preferred?.link else { return nil }
        return URL(string: link)
    }
}

struct VideoUser: Codable, Hashable {
    let id: Int?
    let name: String
    let url: String
}

struct VideoFile: Codable, Hashable {
    let id: Int?
    let quality: String?
    let fileType: String
    let link: String
    let width: Int?
    let height: Int?

    enum CodingKeys: String, CodingKey {
        case id, quality, link, width, height
        case fileType = "file_type"
    }
}

struct PexelsSearchResponse: Codable {
    let page: Int
    let perPage: Int
    let totalResults: Int
    let videos: [Video]
    let nextPage: String?

    enum CodingKeys: String, CodingKey {
        case page, videos
        case perPage = "per_page"
        case totalResults = "total_results"
        case nextPage = "next_page"
    }
}
