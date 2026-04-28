import SwiftUI
import AVFoundation

struct VideoFeedCell: View {
    let video: Video
    let isActive: Bool
    let isLiked: Bool
    let onLike: () -> Void
    let onDoubleTapLike: () -> Void
    let onUserTap: () -> Void
    let onShare: () -> Void

    @StateObject private var vm: VideoPlayerViewModel
    @State private var player: AVPlayer?
    @State private var bursts: [HeartBurst] = []
    @State private var showComments: Bool = false

    init(video: Video,
         isActive: Bool,
         isLiked: Bool,
         onLike: @escaping () -> Void,
         onDoubleTapLike: @escaping () -> Void,
         onUserTap: @escaping () -> Void,
         onShare: @escaping () -> Void) {
        self.video = video
        self.isActive = isActive
        self.isLiked = isLiked
        self.onLike = onLike
        self.onDoubleTapLike = onDoubleTapLike
        self.onUserTap = onUserTap
        self.onShare = onShare
        _vm = StateObject(wrappedValue: VideoPlayerViewModel(video: video))
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black

                // Thumbnail under the player so we never show a flash of black
                // while loading.
                AsyncImage(url: URL(string: video.image)) { phase in
                    switch phase {
                    case .success(let img): img.resizable().scaledToFill()
                    default: Color.black
                    }
                }
                .clipped()

                VideoPlayerView(player: player)
                    .opacity(vm.state == .ready ? 1 : 0)
                    .animation(.easeInOut(duration: 0.2), value: vm.state)

                switch vm.state {
                case .loading, .idle:
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(.white)
                case .failed(let message):
                    retryOverlay(message: message)
                case .ready:
                    EmptyView()
                }

                // Hit area for tap (pause/play) + double-tap (like with burst).
                // Has to live ABOVE the player but BELOW the action rail so the
                // like/comment/share buttons still receive their own taps.
                TapCatcher(
                    onSingle: { vm.setActive(!vm.isActive) },
                    onDouble: { location in
                        triggerBurst(at: location)
                        onDoubleTapLike()
                        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                    }
                )

                // Heart bursts (animated, ephemeral).
                ForEach(bursts) { burst in burst }

                // Pause indicator when the user manually paused with single tap.
                if vm.state == .ready, !vm.isActive {
                    Image(systemName: "play.fill")
                        .font(.system(size: 70, weight: .black))
                        .foregroundStyle(.white.opacity(0.85))
                        .shadow(radius: 6)
                        .transition(.scale.combined(with: .opacity))
                }

                VideoOverlayView(
                    video: video,
                    isLiked: isLiked,
                    likeCount: estimatedLikeCount,
                    onLike: onLike,
                    onComment: { showComments = true },
                    onShare: onShare,
                    onUserTap: onUserTap
                )

                // Bottom-of-cell scrubbable progress bar. Shown only when the
                // player is ready so it doesn't render against the thumbnail.
                if vm.state == .ready, vm.duration > 0 {
                    VStack {
                        Spacer()
                        VideoProgressBar(
                            progress: vm.duration > 0 ? vm.currentTime / vm.duration : 0,
                            onScrubStart: { vm.isScrubbing = true },
                            onScrub: { vm.seek(toFraction: $0) },
                            onScrubEnd: { _ in vm.isScrubbing = false }
                        )
                        .padding(.horizontal, 6)
                        .padding(.bottom, 2)
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
        .onAppear {
            if player == nil { player = vm.makePlayer() }
            vm.setActive(isActive)
        }
        .onChange(of: isActive) { newValue in
            vm.setActive(newValue)
        }
        .sheet(isPresented: $showComments) {
            CommentsSheet(video: video)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .animation(.easeInOut(duration: 0.18), value: vm.isActive)
    }

    private func triggerBurst(at location: CGPoint) {
        let burst = HeartBurst(position: location)
        bursts.append(burst)
        // Auto-remove after the burst's animation has clearly finished.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            bursts.removeAll { $0.id == burst.id }
        }
    }

    private func retryOverlay(message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 42, weight: .semibold))
                .foregroundStyle(.yellow)
            Text(L10n.videoPlayError)
                .font(.headline).foregroundStyle(.white)
            Text(message)
                .font(.caption).foregroundStyle(.white.opacity(0.7))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button(L10n.retry) { vm.retry() }
                .buttonStyle(.borderedProminent)
                .tint(.white)
                .foregroundStyle(.black)
        }
    }

    /// Pexels doesn't expose like counts; derive a stable pseudo-count from the id
    /// plus the locally-liked bump so the UI feels alive.
    private var estimatedLikeCount: Int {
        let base = (video.id % 9_000) + 1_200
        return base + (isLiked ? 1 : 0)
    }
}
