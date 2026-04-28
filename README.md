# ShortFeed

A TikTok-style vertical video feed iOS app.

**Stack:** Swift 5.9 · SwiftUI · MVVM · AVPlayer · Combine · Pexels API
**Min iOS:** 16.0 · **No third-party runtime dependencies**

---

## Setup

1. **Get a free Pexels API key** at <https://www.pexels.com/api/>.
2. **Add the key** to [`Config.xcconfig`](Config.xcconfig):
   ```
   PEXELS_API_KEY = your_actual_key_here
   ```
   The Info.plist references `$(PEXELS_API_KEY)` so the key flows into the bundle at build time. For a private override that won't be committed, copy to `Config.local.xcconfig` (gitignored) and point Xcode at it.
3. **Generate the Xcode project** (one-time, requires [XcodeGen](https://github.com/yonaskolb/XcodeGen)):
   ```bash
   brew install xcodegen
   ./setup.sh
   ```
   This produces `ShortFeed.xcodeproj` from `project.yml` with the app + test targets wired up.
4. **Open & run**:
   ```bash
   open ShortFeed.xcodeproj
   ```
   Build target: `ShortFeed`. Run tests with `Cmd+U`.

> **No XcodeGen?** Hand-create an Xcode project (File → New → iOS App, SwiftUI, iOS 16), drag in `ShortFeed/` and `ShortFeedTests/`, set `Config.xcconfig` as the project-level config, and add `ShortFeedTests/Fixtures/pexels_search_sample.json` to the test target's resources.

---

## What's in the box

### Spec requirements
- **Vertical paged feed** with autoplay + pause-on-scroll-away
- **Per-cell overlay**: username, caption, like (real), comment (sheet), share (real)
- **Profile screen**: avatar, username, stats, 3-col grid, tap to play
- **AVPlayer** with a pooled-player service (≤ 5 live, ± 2 prefetched, ± 3 retained)
- **UserDefaults** persistence for likes, surfaced via Combine
- **200+ videos** loaded across 3 paged Pexels calls + infinite-scroll prefetch
- **Unit tests** for JSON parsing, like persistence, and the feed view-model

### Creative additions (beyond spec)
- **Double-tap-to-like with animated heart burst** at the exact tap location, heavy haptic
- **Single-tap to pause/play** with a translucent ▶︎ indicator
- **Persistent mute toggle** (top-right speaker), applied to every pooled AVPlayer
- **Scrubbable progress bar** at the bottom of every cell — drag to seek, light haptic on grab
- **Comments bottom sheet** with mocked, deterministically-seeded comments per video, plus a working in-session composer
- **"For You" header** + page-change selection haptic on every swipe
- **Animated like count** (`.contentTransition(.numericText())`) — rolling digits
- **Real "Liked" Profile tab** — replaces the placeholder. Live grid of every video you've liked, populated from a session-scoped video cache; updates the moment you double-tap

---

## Architecture

```
                 ┌─────────────────────────────────────────────┐
                 │                   Views                     │
                 │ FeedView ─ VideoFeedCell ─ VideoOverlayView │
                 │ HeartBurst · TapCatcher · VideoProgressBar  │
                 │ CommentsSheet · LikedFeedView · ProfileView │
                 └─────────┬───────────────────────┬───────────┘
                           │ @StateObject          │ @StateObject
                           ▼                       ▼
                 ┌────────────────────┐    ┌────────────────────┐
                 │ FeedViewModel      │    │ ProfileViewModel   │
                 │ VideoPlayerVM      │    │ LikedFeedViewModel │
                 │ MuteViewModel      │    │                    │
                 └────┬──────┬────────┘    └────────┬───────────┘
                      │      │                     │
                      ▼      ▼                     ▼
       ┌──────────────────┐ ┌────────────────────┐ ┌────────────────────┐
       │ PexelsService    │ │ VideoPlayerService │ │ PersistenceService │
       │ (URLSession +    │ │ (LRU AVPlayer pool,│ │ (UserDefaults +    │
       │  async/await,    │ │  single active,    │ │  Combine pubs:     │
       │  Codable decode) │ │  global mute, seek)│ │  liked + muted)    │
       └────────┬─────────┘ └─────────┬──────────┘ └─────────┬──────────┘
                │                     │                      │
                ▼                     ▼                      ▼
         Pexels REST API      AVURLAsset / AVPlayer    UserDefaults

                       ┌────────────────────────┐
                       │ VideoCacheStore        │
                       │ (in-mem session index, │
                       │  drives Liked tab)     │
                       └────────────────────────┘
```

```
iosProject/
├── Config.xcconfig                 API key + build settings
├── project.yml                     XcodeGen spec (source of truth)
├── setup.sh                        Generates ShortFeed.xcodeproj
├── ShortFeed/
│   ├── ShortFeedApp.swift          Tabs: Feed + Liked
│   ├── Config/APIConfig.swift
│   ├── Models/{Video,UserProfile}.swift
│   ├── Services/
│   │   ├── PexelsService.swift     Search API
│   │   ├── VideoPlayerService.swift LRU pool, mute, seek
│   │   ├── PersistenceService.swift UserDefaults + Combine
│   │   └── VideoCacheStore.swift   Session-scoped video index
│   ├── ViewModels/
│   │   ├── FeedViewModel.swift
│   │   ├── ProfileViewModel.swift
│   │   └── VideoPlayerViewModel.swift
│   ├── Views/
│   │   ├── FeedView.swift          + MuteViewModel, top bar
│   │   ├── VideoFeedCell.swift
│   │   ├── VideoOverlayView.swift
│   │   ├── VideoPlayerView.swift   AVPlayerLayer UIViewRep
│   │   ├── HeartBurst.swift        Double-tap heart particle
│   │   ├── TapCatcher.swift        UIKit tap recognizer bridge
│   │   ├── VideoProgressBar.swift  Scrubbable bar
│   │   ├── CommentsSheet.swift     Mocked thread + composer
│   │   ├── ProfileView.swift       Per-creator profile
│   │   └── LikedFeedView.swift     "Profile" tab — your likes
│   └── Resources/{Info.plist, L10n.swift, en.lproj/Localizable.strings}
└── ShortFeedTests/
    ├── VideoParsingTests.swift     decode fixture → assert fields
    ├── LikePersistenceTests.swift  toggle twice → unliked
    ├── FeedViewModelTests.swift    bootstrap + dedupe + likes
    └── Fixtures/pexels_search_sample.json
```

### Behavior notes

- **Vertical paging:** SwiftUI's `TabView(.page)` is horizontal-only on iOS 16. The feed rotates the TabView 90° and counter-rotates each cell so the page-snap gesture becomes vertical. iOS 17 would replace this with `ScrollView` + `.scrollTargetBehavior(.paging)`.
- **Player pool:** `VideoPlayerService` keeps an LRU pool of up to 5 `AVPlayer`s keyed by URL. Adjacent ±1 / ±2 cells are warmed via `AVURLAsset` + `AVPlayerItem` ahead of time. When a cell is more than 3 pages from the active index, the VM calls `release(url:)` which `pause()`es and `replaceCurrentItem(nil)`s — matching the spec.
- **720p preference:** `Video.bestStreamURL` picks the mp4 file with `height` closest to 720, falling back to any HD/SD mp4. Reasonable on cellular, sharp on a phone screen.
- **Prefetch:** When the active index reaches `(count - 5)`, `FeedViewModel.fetchNextPage()` fires. Initial bootstrap loads pages 1–3 (~240 videos).
- **Likes:** `Set<Int>` persisted to UserDefaults under `liked_video_ids`. Combine publisher feeds both the cell hearts and the Liked tab.
- **Mute:** UserDefaults-backed (`feed_muted`). `MuteViewModel` bridges persistence and `VideoPlayerService.setMuted`, which mutates every pooled player and primes new ones with the current state.
- **Comments:** Bottom sheet with `[.medium, .large]` detents. Comments are deterministically seeded from `video.id` via a tiny xorshift64 PRNG so the same clip always renders the same thread (good for screenshots). User-typed comments live for the current session.
- **Liked tab:** `VideoCacheStore` indexes every Video the feed has ever loaded this session. `LikedFeedViewModel` `combineLatest`s `likedIDsPublisher` × the cache, so the tab updates the instant you double-tap.
- **Offline / resilience:** Thumbnails use `AsyncImage` (URLCache-backed). On video load failure, the cell shows the retry overlay; whole-feed errors get their own retry button.
- **Localization:** All copy goes through `NSLocalizedString` via `L10n`. `en.lproj` is populated; adding more locales is one folder away.

---

## Tradeoffs

**SwiftUI paged TabView vs UICollectionView.** The rotated `TabView(.page)` keeps the hierarchy declarative and integrates cleanly with `@StateObject` view models. The downside: the rotate trick is awkward, and iOS 16 SwiftUI doesn't expose the underlying scroll position. A vertical-paged `UICollectionView` with diffable data source would give finer prefetch/recycle control and scale past ~500 cells, at the cost of a representable wrapper. For ~200 cells the SwiftUI approach is the right size.

**UserDefaults vs CoreData/SwiftData.** Likes are a single `Set<Int>` — no relations, no queries, tiny working set. UserDefaults is one line per read/write. CoreData would be appropriate if comments/history/drafts were real. SwiftData is the modern pick but requires iOS 17 (we deploy iOS 16). If the schema grows, swap implementations behind `PersistenceServiceProtocol` — call sites won't change.

**Pool size of 5.** Each AVPlayer holds decoder resources and ~10–30 MB of buffered video. Five gives smooth back-and-forth swiping (current ± 2) without OOM pressure on older devices. Higher = more cache hits, but `AVFoundation` complains past ~7 concurrent decoders. Lower (3) makes a swipe-back feel sluggish.

**Mock comments / mock follower counts.** Pexels exposes neither. Comments are seeded deterministically by video id; follower stats are derived from a hash of the username. Real data would need a backend. Documented and intentional.

**`VideoCacheStore` is a singleton.** Pragmatic for a session-scoped render-only side index. A cleaner long-term shape would inject through the environment, but that's a lot of surface area for what's effectively a `[Int: Video]` lookup table.

**`TapCatcher` (UIKit bridge) only exists because of iOS 16.** SwiftUI's `onTapGesture(count:coordinateSpace:)` with location is iOS 17+. When the deployment target moves up, `TapCatcher.swift` can be deleted and the heart-burst gesture becomes a one-line `SpatialTapGesture`.

---

## Known limitations / what I'd improve with more time

- **Real comments backend.** The UI is built; it just needs an API. Next step would be a `CommentsService` with paged fetching, optimistic posting, and rate-limit handling.
- **Bytewise video cache.** Today we rely on AVPlayer's HTTP buffer. Adding `URLCache` for the manifest fetch + an `AVAssetResourceLoaderDelegate` would let scrolled-back videos resume instantly without re-fetching.
- **Telemetry.** No analytics for like-rate, scroll velocity, watch-time, errors. Would add `os_signpost` for performance traces and a thin `AnalyticsService` for product metrics.
- **Accessibility audit.** Buttons have system labels but the cell needs explicit `.accessibilityLabel` ("Video by Jane Doe, liked, 1.4K likes") and Dynamic Type for the overlay text. Heart-burst is a nice-to-have for sighted users — VO users get the standard like button.
- **VoiceOver order.** The rotation trick can confuse the accessibility traversal order; needs `.accessibilityElement(children:)` containers tuned per cell.
- **iPad / landscape.** Locked to portrait phones for now (the rotation trick assumes that). A real iPad layout would be a side rail + smaller portrait window.
- **Tests for `VideoPlayerService` and the new `VideoCacheStore`.** Player pool behavior is covered indirectly via `FeedViewModel`; a focused test (preload → release → preload again must not leak) is worth adding. Likewise a deterministic test for the mute propagation across pooled players.
- **iOS 17 cleanups.** `Observation` + `@Bindable` would shrink the VM glue. `ScrollView(.vertical) + .scrollTargetBehavior(.paging)` would replace the rotated TabView. `SpatialTapGesture` would replace `TapCatcher`. All trivial when min target moves up.
- **Localization.** Strings are routed through `NSLocalizedString` and ready for translation, but only `en.lproj` is populated.
- **Pull-to-refresh** on the feed and a "shuffle" button would be a small, high-value add.
- **Skeleton loading state** for the very first frame instead of a centered spinner — feels more polished.

---

## Testing

```bash
xcodebuild -project ShortFeed.xcodeproj -scheme ShortFeed \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```

Three test classes:

- `VideoParsingTests` — decodes the fixture JSON, asserts every documented field, plus the 720p preference rule.
- `LikePersistenceTests` — toggle-twice idempotency, cross-instance persistence, storage-key contract (`liked_video_ids`).
- `FeedViewModelTests` — bootstrap with a mock service produces non-empty, deduplicated videos, and like-toggling reflects in the VM via the Combine publisher.

---

## TestFlight

I haven't published a TestFlight build (no Apple Developer team available for this submission). Steps for the reviewer to put it on TestFlight against your own team:

1. Open `ShortFeed.xcodeproj` and select the `ShortFeed` target.
2. Signing & Capabilities → set your Team and a unique bundle id (`com.<yourorg>.shortfeed` is fine).
3. Product → Archive (any iOS device or `Any iOS Device (arm64)` build).
4. Window → Organizer → Distribute App → App Store Connect → Upload.
5. In App Store Connect → TestFlight, add internal testers and they'll receive an invite.

The app submits with no special entitlements; it only needs network access for the Pexels API and the video CDN (already declared in `NSAppTransportSecurity` in `project.yml`).

---

## Notable bug fixes during development

- **Pexels began returning `"quality": null`** on some video files. Original `VideoFile.quality` was non-optional, causing `JSONDecoder` to throw `valueNotFound` ("data couldn't be read because it is missing") and the whole feed to error out. Fixed by making `quality` optional and updating the one usage in `bestStreamURL`. The 720p preference path doesn't depend on `quality`, so playback selection is unaffected.
