import SwiftUI

struct VideoOverlayView: View {
    let video: Video
    let isLiked: Bool
    let likeCount: Int
    let onLike: () -> Void
    let onComment: () -> Void
    let onShare: () -> Void
    let onUserTap: () -> Void

    var body: some View {
        ZStack(alignment: .bottom) {
            // Subtle gradient so text stays readable on bright frames.
            LinearGradient(
                colors: [.clear, .black.opacity(0.55)],
                startPoint: .center,
                endPoint: .bottom
            )
            .allowsHitTesting(false)
            .frame(maxHeight: .infinity, alignment: .bottom)

            HStack(alignment: .bottom) {
                metadata
                Spacer(minLength: 12)
                actionRail
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
    }

    private var metadata: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button(action: onUserTap) {
                Text("@\(video.user.name)")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.white)
                    .shadow(radius: 4)
            }
            .buttonStyle(.plain)

            Text(video.caption)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.92))
                .lineLimit(2)
                .shadow(radius: 4)
        }
    }

    private var actionRail: some View {
        VStack(spacing: 22) {
            VStack(spacing: 4) {
                Button(action: handleLike) {
                    Image(systemName: isLiked ? "heart.fill" : "heart")
                        .font(.system(size: 32, weight: .semibold))
                        .foregroundStyle(isLiked ? Color.red : .white)
                        .shadow(radius: 4)
                        .scaleEffect(isLiked ? 1.08 : 1.0)
                        .animation(.spring(response: 0.3, dampingFraction: 0.55), value: isLiked)
                }
                .buttonStyle(.plain)
                Text("\(likeCount)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .shadow(radius: 3)
                    .contentTransition(.numericText())
                    .animation(.snappy, value: likeCount)
            }

            Button(action: onComment) {
                Image(systemName: "bubble.right.fill")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(.white)
                    .shadow(radius: 4)
            }
            .buttonStyle(.plain)

            Button(action: onShare) {
                Image(systemName: "arrowshape.turn.up.right.fill")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(.white)
                    .shadow(radius: 4)
            }
            .buttonStyle(.plain)
        }
    }

    private func handleLike() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        onLike()
    }
}
