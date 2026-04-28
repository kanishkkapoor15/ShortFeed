import Foundation
import Combine

/// Lightweight in-memory store of every Video object the app has seen this session.
/// Used by the Liked tab so it can resolve liked-IDs back into displayable Video
/// objects without re-fetching. Insertion order is preserved (LRU-ish: re-upserting
/// moves to end) so the Liked feed shows newest-liked-first when combined with the
/// liked-IDs set in PersistenceService.
final class VideoCacheStore {
    static let shared = VideoCacheStore()

    private let lock = NSLock()
    private var byID: [Int: Video] = [:]
    private var order: [Int] = []
    private let subject = CurrentValueSubject<[Video], Never>([])

    var publisher: AnyPublisher<[Video], Never> { subject.eraseToAnyPublisher() }

    func upsert(_ videos: [Video]) {
        lock.lock()
        for v in videos {
            if byID[v.id] == nil {
                order.append(v.id)
            }
            byID[v.id] = v
        }
        let snapshot = order.compactMap { byID[$0] }
        lock.unlock()
        subject.send(snapshot)
    }

    func videos(matching ids: Set<Int>) -> [Video] {
        lock.lock()
        defer { lock.unlock() }
        return order.compactMap { ids.contains($0) ? byID[$0] : nil }
    }

    func all() -> [Video] {
        lock.lock()
        defer { lock.unlock() }
        return order.compactMap { byID[$0] }
    }
}
