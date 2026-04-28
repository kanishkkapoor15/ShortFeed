import SwiftUI

/// Thin TikTok-style scrubbable progress bar. Idle state: 2pt translucent line.
/// While dragging: thickens, shows a knob, and reports fractional position so the
/// view model can seek the underlying AVPlayer.
struct VideoProgressBar: View {
    let progress: Double             // 0...1
    let onScrubStart: () -> Void
    let onScrub: (Double) -> Void    // 0...1
    let onScrubEnd: (Double) -> Void

    @State private var isDragging: Bool = false
    @State private var dragFraction: Double = 0

    var body: some View {
        GeometryReader { geo in
            let displayed = isDragging ? dragFraction : progress
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.25))
                    .frame(height: isDragging ? 5 : 2)

                Capsule()
                    .fill(Color.white.opacity(0.95))
                    .frame(width: max(0, geo.size.width * CGFloat(displayed)),
                           height: isDragging ? 5 : 2)

                if isDragging {
                    Circle()
                        .fill(.white)
                        .frame(width: 12, height: 12)
                        .offset(x: max(0, geo.size.width * CGFloat(displayed) - 6))
                        .shadow(color: .black.opacity(0.3), radius: 3)
                }
            }
            .frame(height: 18)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        if !isDragging {
                            isDragging = true
                            onScrubStart()
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        }
                        let f = max(0, min(1, value.location.x / geo.size.width))
                        dragFraction = f
                        onScrub(f)
                    }
                    .onEnded { _ in
                        let final = dragFraction
                        isDragging = false
                        onScrubEnd(final)
                    }
            )
            .animation(.easeInOut(duration: 0.18), value: isDragging)
        }
        .frame(height: 18)
    }
}
