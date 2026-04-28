import Foundation
import Combine

@MainActor
final class FeedViewModel: ObservableObject {
    enum LoadState: Equatable {
        case idle
        case loading
        case loaded
        case error(String)
    }

    @Published private(set) var videos: [Video] = []
    @Published private(set) var state: LoadState = .idle
    @Published private(set) var likedIDs: Set<Int> = []
    @Published var currentIndex: Int = 0

    private let service: PexelsServiceProtocol
    private let persistence: PersistenceServiceProtocol
    private let player: VideoPlayerService

    private var nextPage: Int = 1
    private let initialPageCap: Int
    private var hasMore: Bool = true
    private var isFetching: Bool = false
    private var cancellables = Set<AnyCancellable>()

    init(service: PexelsServiceProtocol = PexelsService(),
         persistence: PersistenceServiceProtocol = PersistenceService.shared,
         player: VideoPlayerService = .shared,
         initialPageCap: Int = APIConfig.maxInitialPages) {
        self.service = service
        self.persistence = persistence
        self.player = player
        self.initialPageCap = initialPageCap

        persistence.likedIDsPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in self?.likedIDs = $0 }
            .store(in: &cancellables)
    }

    func bootstrap() async {
        guard videos.isEmpty else { return }
        state = .loading
        await loadInitialPages()
    }

    private func loadInitialPages() async {
        do {
            var collected: [Video] = []
            for page in 1...initialPageCap {
                let response = try await service.searchVideos(
                    query: APIConfig.defaultQuery,
                    page: page,
                    perPage: APIConfig.perPage
                )
                collected.append(contentsOf: response.videos)
                if response.nextPage == nil { hasMore = false; break }
            }
            self.videos = dedupe(collected)
            self.nextPage = initialPageCap + 1
            self.state = .loaded
            VideoCacheStore.shared.upsert(self.videos)
            preloadAround(index: 0)
        } catch {
            self.state = .error(error.localizedDescription)
        }
    }

    func retry() {
        state = .idle
        nextPage = 1
        hasMore = true
        videos = []
        Task { await bootstrap() }
    }

    func onPageChanged(to index: Int) {
        guard videos.indices.contains(index) else { return }
        currentIndex = index
        if let url = videos[index].bestStreamURL {
            player.play(url: url)
        }
        preloadAround(index: index)
        evictFar(index: index)
        if index >= videos.count - APIConfig.prefetchThreshold {
            Task { await fetchNextPage() }
        }
    }

    /// Per spec: when a cell is more than 3 pages from the active index, fully
    /// pause + replaceCurrentItem(nil) so we don't keep AVPlayers alive off-screen.
    private func evictFar(index: Int) {
        for (i, video) in videos.enumerated() where abs(i - index) > 3 {
            if let url = video.bestStreamURL {
                player.release(url: url)
            }
        }
    }

    private func preloadAround(index: Int) {
        for offset in [1, 2, -1] {
            let i = index + offset
            guard videos.indices.contains(i),
                  let url = videos[i].bestStreamURL else { continue }
            player.preload(url: url)
        }
    }

    func fetchNextPage() async {
        guard hasMore, !isFetching else { return }
        isFetching = true
        defer { isFetching = false }
        do {
            let response = try await service.searchVideos(
                query: APIConfig.defaultQuery,
                page: nextPage,
                perPage: APIConfig.perPage
            )
            let merged = dedupe(videos + response.videos)
            self.videos = merged
            VideoCacheStore.shared.upsert(merged)
            self.nextPage += 1
            if response.nextPage == nil { hasMore = false }
        } catch {
            // Silent failure for pagination — feed already has content.
        }
    }

    func toggleLike(_ video: Video) {
        persistence.toggleLike(video.id)
    }

    /// Used by the double-tap gesture: only flips off→on. A double-tap should
    /// never accidentally unlike (matches TikTok/Instagram behavior).
    func likeIfNeeded(_ video: Video) {
        persistence.likeIfNeeded(video.id)
    }

    func isLiked(_ video: Video) -> Bool {
        likedIDs.contains(video.id)
    }

    private func dedupe(_ input: [Video]) -> [Video] {
        var seen = Set<Int>()
        return input.filter { seen.insert($0.id).inserted }
    }
}
