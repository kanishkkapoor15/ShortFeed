import Foundation

struct UserProfile: Identifiable, Hashable {
    let id: String
    let name: String
    let externalURL: String
    let videos: [Video]

    // Mocked social stats — Pexels doesn't expose these.
    let followers: Int
    let following: Int

    var videoCount: Int { videos.count }

    init(name: String, externalURL: String, videos: [Video]) {
        self.id = name
        self.name = name
        self.externalURL = externalURL
        self.videos = videos
        // Deterministic mocked stats so the same user shows stable numbers across launches.
        var hasher = Hasher()
        hasher.combine(name)
        let seed = abs(hasher.finalize())
        self.followers = 1_000 + (seed % 250_000)
        self.following = 50 + (seed % 800)
    }
}
