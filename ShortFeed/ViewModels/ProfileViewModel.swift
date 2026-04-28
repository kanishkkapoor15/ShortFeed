import Foundation
import Combine

@MainActor
final class ProfileViewModel: ObservableObject {
    @Published private(set) var profile: UserProfile
    @Published private(set) var totalLikes: Int = 0

    private let persistence: PersistenceServiceProtocol
    private var cancellables = Set<AnyCancellable>()

    init(user: VideoUser,
         allVideos: [Video],
         persistence: PersistenceServiceProtocol = PersistenceService.shared) {
        let userVideos = allVideos.filter { $0.user.name == user.name }
        self.profile = UserProfile(name: user.name,
                                   externalURL: user.url,
                                   videos: userVideos)
        self.persistence = persistence

        persistence.likedIDsPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] liked in
                guard let self else { return }
                self.totalLikes = self.profile.videos
                    .reduce(0) { $0 + (liked.contains($1.id) ? 1 : 0) }
            }
            .store(in: &cancellables)
    }
}
