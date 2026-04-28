import Foundation

enum APIConfig {
    static let pexelsAPIKey: String = {
        if let key = Bundle.main.object(forInfoDictionaryKey: "PEXELS_API_KEY") as? String,
           !key.isEmpty {
            return key
        }
        return "REPLACE_WITH_YOUR_PEXELS_API_KEY"
    }()

    static let pexelsBaseURL = URL(string: "https://api.pexels.com/videos/search")!
    static let defaultQuery = "people"
    static let perPage = 80
    static let maxInitialPages = 3
    static let prefetchThreshold = 5
}
