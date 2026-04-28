import SwiftUI

@main
struct ShortFeedApp: App {
    init() {
        // Ensure status bar is light over our dark feed.
        UIScrollView.appearance().contentInsetAdjustmentBehavior = .never
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .preferredColorScheme(.dark)
        }
    }
}

struct RootTabView: View {
    @StateObject private var feedVM = FeedViewModel()

    var body: some View {
        TabView {
            FeedView()
                .tabItem { Label(L10n.tabHome, systemImage: "play.rectangle.fill") }

            LikedFeedView()
                .tabItem { Label(L10n.tabProfile, systemImage: "person.crop.circle") }
        }
        .tint(.white)
    }
}

/// Pexels has no concept of "the current user". Show a friendly placeholder
/// rather than faking an account — profile pages are reachable from feed taps.
private struct CurrentUserProfilePlaceholder: View {
    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                VStack(spacing: 14) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 80))
                        .foregroundStyle(.white.opacity(0.85))
                    Text(L10n.profilePlaceholderTitle)
                        .font(.headline).foregroundStyle(.white)
                    Text(L10n.profilePlaceholderBody)
                        .font(.caption).foregroundStyle(.white.opacity(0.65))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
            }
            .navigationTitle(L10n.tabProfile)
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
