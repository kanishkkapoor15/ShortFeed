import Foundation

protocol PexelsServiceProtocol {
    func searchVideos(query: String, page: Int, perPage: Int) async throws -> PexelsSearchResponse
}

enum PexelsServiceError: LocalizedError {
    case missingAPIKey
    case invalidResponse(status: Int)
    case decoding(Error)
    case transport(Error)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey: return "Pexels API key is missing. Set PEXELS_API_KEY in Info.plist."
        case .invalidResponse(let status): return "Server returned status \(status)."
        case .decoding(let err): return "Failed to decode response: \(err.localizedDescription)"
        case .transport(let err): return "Network error: \(err.localizedDescription)"
        }
    }
}

final class PexelsService: PexelsServiceProtocol {
    private let session: URLSession
    private let decoder: JSONDecoder
    private let apiKey: String

    init(session: URLSession = .shared, apiKey: String = APIConfig.pexelsAPIKey) {
        let config = session.configuration
        config.waitsForConnectivity = true
        self.session = URLSession(configuration: config)
        self.decoder = JSONDecoder()
        self.apiKey = apiKey
    }

    func searchVideos(query: String,
                      page: Int,
                      perPage: Int = APIConfig.perPage) async throws -> PexelsSearchResponse {
        guard !apiKey.isEmpty, apiKey != "REPLACE_WITH_YOUR_PEXELS_API_KEY" else {
            throw PexelsServiceError.missingAPIKey
        }

        var components = URLComponents(url: APIConfig.pexelsBaseURL, resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "query", value: query),
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "per_page", value: String(perPage))
        ]

        var request = URLRequest(url: components.url!)
        request.httpMethod = "GET"
        request.setValue(apiKey, forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw PexelsServiceError.transport(error)
        }

        guard let http = response as? HTTPURLResponse else {
            throw PexelsServiceError.invalidResponse(status: -1)
        }
        guard (200..<300).contains(http.statusCode) else {
            throw PexelsServiceError.invalidResponse(status: http.statusCode)
        }

        do {
            return try decoder.decode(PexelsSearchResponse.self, from: data)
        } catch {
            throw PexelsServiceError.decoding(error)
        }
    }
}
