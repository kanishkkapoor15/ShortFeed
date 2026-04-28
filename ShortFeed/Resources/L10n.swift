import Foundation

/// Centralized NSLocalizedString lookups so user-facing copy can be translated
/// without hunting through view files. Keys mirror the Localizable.strings file.
enum L10n {
    static var retry: String {
        NSLocalizedString("retry", value: "Retry", comment: "Retry button")
    }
    static var feedLoadError: String {
        NSLocalizedString("feed.load_error", value: "Couldn't load feed", comment: "Feed load failure title")
    }
    static var videoPlayError: String {
        NSLocalizedString("video.play_error", value: "Couldn't play this video", comment: "Per-video playback failure title")
    }
    static var noPlayableFile: String {
        NSLocalizedString("video.no_playable_file", value: "No playable file in this video.", comment: "Shown when no mp4 variant is available")
    }
    static var profileFollowing: String {
        NSLocalizedString("profile.following", value: "Following", comment: "Profile stat label")
    }
    static var profileFollowers: String {
        NSLocalizedString("profile.followers", value: "Followers", comment: "Profile stat label")
    }
    static var profileLikes: String {
        NSLocalizedString("profile.likes", value: "Likes", comment: "Profile stat label")
    }
    static var profileVideos: String {
        NSLocalizedString("profile.videos", value: "Videos", comment: "Profile stat label")
    }
    static var profilePlaceholderTitle: String {
        NSLocalizedString("profile.placeholder.title", value: "Sign in to see your profile", comment: "Empty profile state")
    }
    static var profilePlaceholderBody: String {
        NSLocalizedString("profile.placeholder.body", value: "Tap any @username in the feed to view that creator's profile.", comment: "Empty profile state body")
    }
    static var tabHome: String {
        NSLocalizedString("tab.home", value: "Home", comment: "Tab bar label")
    }
    static var tabProfile: String {
        NSLocalizedString("tab.profile", value: "Profile", comment: "Tab bar label")
    }
}
