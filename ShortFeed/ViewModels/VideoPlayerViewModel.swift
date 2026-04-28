import Foundation
import AVFoundation
import Combine

@MainActor
final class VideoPlayerViewModel: ObservableObject {
    enum PlaybackState: Equatable {
        case idle
        case loading
        case ready
        case failed(String)
    }

    @Published private(set) var state: PlaybackState = .idle
    @Published private(set) var isActive: Bool = false
    @Published private(set) var currentTime: Double = 0
    @Published private(set) var duration: Double = 0
    @Published var isScrubbing: Bool = false

    let video: Video
    private let service: VideoPlayerService
    private var statusObservation: NSKeyValueObservation?
    private var failureObserver: NSObjectProtocol?
    private var timeObserver: Any?
    private weak var observedPlayer: AVPlayer?

    var streamURL: URL? { video.bestStreamURL }

    init(video: Video, service: VideoPlayerService = .shared) {
        self.video = video
        self.service = service
    }

    deinit {
        if let observer = failureObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        if let token = timeObserver {
            observedPlayer?.removeTimeObserver(token)
        }
        statusObservation?.invalidate()
    }

    func seek(toFraction fraction: Double) {
        guard let url = streamURL, duration > 0 else { return }
        let clamped = max(0, min(1, fraction))
        let target = clamped * duration
        currentTime = target
        service.seek(url: url, to: target)
    }

    func makePlayer() -> AVPlayer? {
        guard let url = streamURL else {
            state = .failed(L10n.noPlayableFile)
            return nil
        }
        state = .loading
        let player = service.player(for: url)
        observe(player: player)
        return player
    }

    func setActive(_ active: Bool) {
        guard let url = streamURL else { return }
        isActive = active
        if active {
            service.play(url: url)
        } else {
            service.pause(url: url)
        }
    }

    func retry() {
        guard let url = streamURL else { return }
        service.release(url: url)
        state = .idle
        _ = makePlayer()
        if isActive { service.play(url: url) }
    }

    private func observe(player: AVPlayer) {
        statusObservation?.invalidate()
        statusObservation = player.currentItem?.observe(\.status, options: [.new, .initial]) { [weak self] item, _ in
            Task { @MainActor in
                guard let self else { return }
                switch item.status {
                case .readyToPlay:
                    self.state = .ready
                    let secs = item.duration.seconds
                    if secs.isFinite, secs > 0 { self.duration = secs }
                case .failed:
                    self.state = .failed(item.error?.localizedDescription ?? "Playback failed.")
                case .unknown: self.state = .loading
                @unknown default: self.state = .loading
                }
            }
        }

        if let token = timeObserver {
            observedPlayer?.removeTimeObserver(token)
        }
        observedPlayer = player
        let interval = CMTime(seconds: 0.1, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            let secs = time.seconds
            Task { @MainActor [weak self] in
                guard let self, !self.isScrubbing, secs.isFinite else { return }
                self.currentTime = secs
            }
        }

        if let observer = failureObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        failureObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemFailedToPlayToEndTime,
            object: player.currentItem,
            queue: .main
        ) { [weak self] note in
            let error = note.userInfo?[AVPlayerItemFailedToPlayToEndTimeErrorKey] as? Error
            Task { @MainActor in
                self?.state = .failed(error?.localizedDescription ?? "Playback ended unexpectedly.")
            }
        }
    }
}
