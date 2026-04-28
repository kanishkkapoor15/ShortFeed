import SwiftUI
import Combine

struct FeedView: View {
    @StateObject private var vm = FeedViewModel()
    @StateObject private var muteVM = MuteViewModel()
    @State private var navPath: [ProfileNavTarget] = []
    @State private var shareItem: ShareItem?

    var body: some View {
        NavigationStack(path: $navPath) {
            content
                .navigationDestination(for: ProfileNavTarget.self) { target in
                    ProfileView(user: target.user, allVideos: vm.videos)
                }
                .sheet(item: $shareItem) { item in
                    ShareSheet(items: [item.url])
                }
                .toolbar(.hidden, for: .navigationBar)
        }
        .task { await vm.bootstrap() }
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private var content: some View {
        switch vm.state {
        case .idle, .loading where vm.videos.isEmpty:
            loadingView
        case .error(let message) where vm.videos.isEmpty:
            errorView(message: message)
        default:
            feed
        }
    }

    private var feed: some View {
        GeometryReader { geo in
            ZStack(alignment: .topTrailing) {
                TabView(selection: Binding(
                    get: { vm.currentIndex },
                    set: { newIndex in
                        if newIndex != vm.currentIndex {
                            UISelectionFeedbackGenerator().selectionChanged()
                        }
                        vm.onPageChanged(to: newIndex)
                    }
                )) {
                    ForEach(Array(vm.videos.enumerated()), id: \.element.id) { index, video in
                        VideoFeedCell(
                            video: video,
                            isActive: index == vm.currentIndex,
                            isLiked: vm.isLiked(video),
                            onLike: { vm.toggleLike(video) },
                            onDoubleTapLike: { vm.likeIfNeeded(video) },
                            onUserTap: { navPath.append(ProfileNavTarget(user: video.user)) },
                            onShare: {
                                if let url = URL(string: video.url) {
                                    shareItem = ShareItem(url: url)
                                }
                            }
                        )
                        .tag(index)
                        .rotationEffect(.degrees(-90))
                        .frame(width: geo.size.width, height: geo.size.height)
                    }
                }
                .frame(width: geo.size.height, height: geo.size.width)
                .rotationEffect(.degrees(90), anchor: .topLeading)
                .offset(x: geo.size.width)
                .tabViewStyle(.page(indexDisplayMode: .never))

                topBar
            }
        }
        .ignoresSafeArea()
        .background(Color.black)
    }

    private var topBar: some View {
        HStack(spacing: 14) {
            Spacer()
            Text("For You")
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)
                .shadow(radius: 4)
            Spacer()
            Button(action: muteVM.toggle) {
                Image(systemName: muteVM.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(10)
                    .background(.black.opacity(0.35), in: Circle())
                    .shadow(radius: 4)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(muteVM.isMuted ? "Unmute" : "Mute")
        }
        .padding(.horizontal, 16)
        .padding(.top, 50)
    }

    private var loadingView: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            ProgressView()
                .progressViewStyle(.circular)
                .tint(.white)
                .scaleEffect(1.4)
        }
    }

    private func errorView(message: String) -> some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 14) {
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 48, weight: .semibold))
                    .foregroundStyle(.yellow)
                Text(L10n.feedLoadError).font(.headline).foregroundStyle(.white)
                Text(message)
                    .font(.caption).foregroundStyle(.white.opacity(0.75))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                Button(L10n.retry) { vm.retry() }
                    .buttonStyle(.borderedProminent)
            }
        }
    }
}

@MainActor
final class MuteViewModel: ObservableObject {
    @Published private(set) var isMuted: Bool
    private let persistence: PersistenceServiceProtocol
    private let player: VideoPlayerService
    private var cancellables = Set<AnyCancellable>()

    init(persistence: PersistenceServiceProtocol = PersistenceService.shared,
         player: VideoPlayerService = .shared) {
        self.persistence = persistence
        self.player = player
        self.isMuted = persistence.isMuted
        player.setMuted(persistence.isMuted)

        persistence.mutedPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] muted in
                self?.isMuted = muted
                player.setMuted(muted)
            }
            .store(in: &cancellables)
    }

    func toggle() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        persistence.setMuted(!isMuted)
    }
}

// MARK: - Helpers

struct ShareItem: Identifiable {
    let id = UUID()
    let url: URL
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct ProfileNavTarget: Hashable, Identifiable {
    let user: VideoUser
    var id: String { user.name }
}
