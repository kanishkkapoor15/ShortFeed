import SwiftUI

/// Single ephemeral animated heart that bursts outward and fades, anchored at the
/// double-tap location. Identified by `id` so multiple bursts can stack.
struct HeartBurst: View, Identifiable {
    let id = UUID()
    let position: CGPoint

    @State private var scale: CGFloat = 0.4
    @State private var opacity: Double = 0.95
    @State private var rotation: Double = Double.random(in: -18...18)
    @State private var rise: CGFloat = 0

    var body: some View {
        Image(systemName: "heart.fill")
            .font(.system(size: 110, weight: .heavy))
            .foregroundStyle(.red)
            .shadow(color: .black.opacity(0.4), radius: 8, y: 4)
            .scaleEffect(scale)
            .rotationEffect(.degrees(rotation))
            .opacity(opacity)
            .position(x: position.x, y: position.y + rise)
            .allowsHitTesting(false)
            .onAppear {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) {
                    scale = 1.15
                }
                withAnimation(.easeOut(duration: 0.9)) {
                    rise = -90
                    opacity = 0
                }
            }
    }
}
