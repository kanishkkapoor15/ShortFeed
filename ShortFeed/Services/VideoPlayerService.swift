import AVFoundation
import Combine
import Foundation

/// Pools and reuses AVPlayer instances keyed by URL so swiping back/forward doesn't
/// constantly tear down and recreate players. Also exposes a single "active" player
/// so only one cell is audible/playing at a time.
final class VideoPlayerService {
    static let shared = VideoPlayerService()

    private let queue = DispatchQueue(label: "ShortFeed.VideoPlayerService", attributes: .concurrent)
    private var players: [URL: AVPlayer] = [:]
    private var lru: [URL] = []
    private let maxPooled: Int

    private weak var activePlayer: AVPlayer?

    private(set) var isMuted: Bool = false

    init(maxPooled: Int = 5) {
        self.maxPooled = maxPooled
        configureAudioSession()
    }

    func setMuted(_ value: Bool) {
        isMuted = value
        let snapshot: [AVPlayer] = queue.sync { Array(players.values) }
        snapshot.forEach { $0.isMuted = value }
    }

    private func configureAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback, options: [])
            try AVAudioSession.sharedInstance().setActive(true, options: [])
        } catch {
            // Non-fatal; playback will still work, just possibly muted by silent switch.
        }
    }

    func player(for url: URL) -> AVPlayer {
        var existing: AVPlayer?
        queue.sync { existing = players[url] }
        if let p = existing {
            touch(url: url)
            return p
        }

        let asset = AVURLAsset(url: url, options: [
            "AVURLAssetPreferPreciseDurationAndTimingKey": true
        ])
        let item = AVPlayerItem(asset: asset)
        item.preferredForwardBufferDuration = 4
        let player = AVPlayer(playerItem: item)
        player.automaticallyWaitsToMinimizeStalling = true
        player.actionAtItemEnd = .none
        player.isMuted = isMuted

        // Loop playback.
        NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak player] _ in
            player?.seek(to: .zero)
            player?.play()
        }

        queue.async(flags: .barrier) {
            self.players[url] = player
            self.lru.append(url)
            self.evictIfNeeded()
        }
        return player
    }

    /// Create the AVPlayerItem ahead of time (warms HTTP / decoder).
    func preload(url: URL) {
        _ = player(for: url)
    }

    func play(url: URL) {
        let p = player(for: url)
        if let active = activePlayer, active !== p {
            active.pause()
        }
        activePlayer = p
        p.play()
    }

    func pause(url: URL) {
        queue.sync { players[url] }?.pause()
    }

    func seek(url: URL, to seconds: Double) {
        guard let p = (queue.sync { players[url] }) else { return }
        let target = CMTime(seconds: seconds, preferredTimescale: 600)
        p.seek(to: target, toleranceBefore: .zero, toleranceAfter: .zero)
    }

    func pauseAll() {
        queue.sync {
            players.values.forEach { $0.pause() }
        }
        activePlayer = nil
    }

    func release(url: URL) {
        queue.async(flags: .barrier) {
            if let p = self.players.removeValue(forKey: url) {
                p.pause()
                p.replaceCurrentItem(with: nil)
            }
            self.lru.removeAll(where: { $0 == url })
        }
    }

    /// Called when a cell scrolls far off-screen. Pauses + detaches the item but
    /// keeps the URL in the LRU so we can resurrect quickly if user scrolls back.
    func tearDown(url: URL) {
        queue.sync { players[url] }?.pause()
        queue.sync { players[url] }?.replaceCurrentItem(with: nil)
    }

    private func touch(url: URL) {
        queue.async(flags: .barrier) {
            self.lru.removeAll(where: { $0 == url })
            self.lru.append(url)
        }
    }

    private func evictIfNeeded() {
        while lru.count > maxPooled {
            let oldest = lru.removeFirst()
            if let p = players.removeValue(forKey: oldest) {
                p.pause()
            }
        }
    }
}
