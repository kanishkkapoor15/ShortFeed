import SwiftUI
import AVKit
import Combine

/// "Profile" tab — replaces the placeholder with a real feed of locally-liked
/// videos, plus a header with stats. Updates live when the user likes/unlikes
/// from the main feed.
struct LikedFeedView: View {
    @StateObject private var vm = LikedFeedViewModel()
    @State private var selected: Video?

    private let columns = [
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header
                    statsRow
                    Divider().background(Color.white.opacity(0.15))
                    if vm.likedVideos.isEmpty {
                        emptyState
                    } else {
                        grid
                    }
                }
                .padding(.top, 24)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle(L10n.tabProfile)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.black, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .sheet(item: $selected) { v in
                LikedPlayerSheet(video: v)
            }
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            Image(systemName: "person.crop.circle.fill")
                .resizable().scaledToFit()
                .frame(width: 86, height: 86)
                .foregroundStyle(.white.opacity(0.85))
            Text("@you")
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
            Text("Your liked videos, all in one place.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.6))
        }
    }

    private var statsRow: some View {
        HStack(spacing: 32) {
            stat(value: vm.likedVideos.count, label: L10n.profileVideos)
            stat(value: vm.likedVideos.count, label: L10n.profileLikes)
            stat(value: vm.totalDurationSeconds, label: "Seconds")
        }
    }

    private func stat(value: Int, label: String) -> some View {
        VStack(spacing: 2) {
            Text(format(value))
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)
                .contentTransition(.numericText())
                .animation(.snappy, value: value)
            Text(label)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.6))
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "heart.slash")
                .font(.system(size: 56))
                .foregroundStyle(.white.opacity(0.4))
            Text("No likes yet")
                .font(.headline).foregroundStyle(.white)
            Text("Double-tap a video in the feed or hit the heart to save it here.")
                .font(.footnote).foregroundStyle(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
        .padding(.top, 40)
    }

    private var grid: some View {
        LazyVGrid(columns: columns, spacing: 2) {
            ForEach(vm.likedVideos) { video in
                Button { selected = video } label: {
                    thumbnail(for: video)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 2)
    }

    private func thumbnail(for video: Video) -> some View {
        GeometryReader { geo in
            AsyncImage(url: URL(string: video.image)) { phase in
                switch phase {
                case .success(let image): image.resizable().scaledToFill()
                default: Color.white.opacity(0.05)
                }
            }
            .frame(width: geo.size.width, height: geo.size.width * 1.4)
            .clipped()
            .overlay(alignment: .bottomLeading) {
                HStack(spacing: 3) {
                    Image(systemName: "heart.fill").font(.caption2)
                    Text("\(video.duration)s").font(.caption2.weight(.semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 6).padding(.vertical, 3)
                .background(.black.opacity(0.45), in: Capsule())
                .padding(6)
            }
        }
        .aspectRatio(1.0/1.4, contentMode: .fit)
    }

    private func format(_ n: Int) -> String {
        switch n {
        case 1_000_000...: return String(format: "%.1fM", Double(n)/1_000_000)
        case 1_000...: return String(format: "%.1fK", Double(n)/1_000)
        default: return "\(n)"
        }
    }
}

@MainActor
final class LikedFeedViewModel: ObservableObject {
    @Published private(set) var likedVideos: [Video] = []
    private var cancellables = Set<AnyCancellable>()

    var totalDurationSeconds: Int { likedVideos.reduce(0) { $0 + $1.duration } }

    init(persistence: PersistenceServiceProtocol = PersistenceService.shared,
         cache: VideoCacheStore = .shared) {
        // Recompute the liked feed any time either the liked set OR the seen-cache
        // changes — covers the "user likes a brand new video" case.
        Publishers.CombineLatest(persistence.likedIDsPublisher, cache.publisher)
            .receive(on: DispatchQueue.main)
            .map { ids, _ in cache.videos(matching: ids).reversed() }
            .sink { [weak self] in self?.likedVideos = $0 }
            .store(in: &cancellables)
    }
}

private struct LikedPlayerSheet: View {
    let video: Video
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let url = video.bestStreamURL {
                VideoPlayer(player: AVPlayer(url: url))
                    .ignoresSafeArea()
            }
            VStack {
                HStack {
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 30))
                            .foregroundStyle(.white.opacity(0.85))
                            .padding()
                    }
                }
                Spacer()
            }
        }
        .preferredColorScheme(.dark)
    }
}
