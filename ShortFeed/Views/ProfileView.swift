import SwiftUI
import AVKit

struct ProfileView: View {
    @StateObject private var vm: ProfileViewModel
    @State private var selectedVideo: Video?

    init(user: VideoUser, allVideos: [Video]) {
        _vm = StateObject(wrappedValue: ProfileViewModel(user: user, allVideos: allVideos))
    }

    private let columns = [
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2)
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                header
                statsRow
                Divider().background(Color.white.opacity(0.15))
                grid
            }
            .padding(.top, 24)
        }
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("@\(vm.profile.name)")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.white)
            }
        }
        .sheet(item: $selectedVideo) { video in
            FullScreenPlayerSheet(video: video)
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            Image(systemName: "person.crop.circle.fill")
                .resizable()
                .scaledToFit()
                .frame(width: 80, height: 80)
                .foregroundStyle(.white.opacity(0.85))
            Text("@\(vm.profile.name)")
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
        }
    }

    private var statsRow: some View {
        HStack(spacing: 28) {
            stat(value: vm.profile.following, label: L10n.profileFollowing)
            stat(value: vm.profile.followers, label: L10n.profileFollowers)
            stat(value: vm.totalLikes, label: L10n.profileLikes)
            stat(value: vm.profile.videoCount, label: L10n.profileVideos)
        }
    }

    private func stat(value: Int, label: String) -> some View {
        VStack(spacing: 2) {
            Text(format(value))
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)
            Text(label)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.65))
        }
    }

    private var grid: some View {
        LazyVGrid(columns: columns, spacing: 2) {
            ForEach(vm.profile.videos) { video in
                Button {
                    selectedVideo = video
                } label: {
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
                case .success(let image):
                    image.resizable().scaledToFill()
                case .empty:
                    Color.white.opacity(0.05)
                case .failure:
                    Color.white.opacity(0.05)
                        .overlay(Image(systemName: "exclamationmark.triangle")
                            .foregroundStyle(.yellow))
                @unknown default: Color.white.opacity(0.05)
                }
            }
            .frame(width: geo.size.width, height: geo.size.width * 1.4)
            .clipped()
            .overlay(alignment: .bottomLeading) {
                HStack(spacing: 3) {
                    Image(systemName: "play.fill")
                        .font(.caption2)
                    Text("\(video.duration)s")
                        .font(.caption2.weight(.semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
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

private struct FullScreenPlayerSheet: View {
    let video: Video
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let url = video.bestStreamURL {
                VideoPlayer(player: AVPlayer(url: url))
                    .ignoresSafeArea()
                    .onAppear {
                        // Autoplay handled by system VideoPlayer controls.
                    }
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle).foregroundStyle(.yellow)
                    Text("No playable file").foregroundStyle(.white)
                }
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
