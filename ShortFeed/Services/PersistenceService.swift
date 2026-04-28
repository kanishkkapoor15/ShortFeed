import Foundation
import Combine

protocol PersistenceServiceProtocol: AnyObject {
    var likedIDsPublisher: AnyPublisher<Set<Int>, Never> { get }
    func isLiked(_ id: Int) -> Bool
    func toggleLike(_ id: Int)
    func likeIfNeeded(_ id: Int)
    func likedIDs() -> Set<Int>

    var mutedPublisher: AnyPublisher<Bool, Never> { get }
    func setMuted(_ value: Bool)
    var isMuted: Bool { get }
}

final class PersistenceService: PersistenceServiceProtocol {
    static let shared = PersistenceService()

    private let key = "liked_video_ids"
    private let mutedKey = "feed_muted"
    private let defaults: UserDefaults
    private let subject: CurrentValueSubject<Set<Int>, Never>
    private let mutedSubject: CurrentValueSubject<Bool, Never>

    var likedIDsPublisher: AnyPublisher<Set<Int>, Never> {
        subject.eraseToAnyPublisher()
    }

    var mutedPublisher: AnyPublisher<Bool, Never> {
        mutedSubject.eraseToAnyPublisher()
    }

    var isMuted: Bool { mutedSubject.value }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let initial = Self.load(from: defaults, key: key)
        self.subject = CurrentValueSubject(initial)
        self.mutedSubject = CurrentValueSubject(defaults.bool(forKey: mutedKey))
    }

    func setMuted(_ value: Bool) {
        guard mutedSubject.value != value else { return }
        mutedSubject.send(value)
        defaults.set(value, forKey: mutedKey)
    }

    func likeIfNeeded(_ id: Int) {
        var current = subject.value
        guard !current.contains(id) else { return }
        current.insert(id)
        subject.send(current)
        persist(current)
    }

    func isLiked(_ id: Int) -> Bool {
        subject.value.contains(id)
    }

    func likedIDs() -> Set<Int> {
        subject.value
    }

    func toggleLike(_ id: Int) {
        var current = subject.value
        if current.contains(id) {
            current.remove(id)
        } else {
            current.insert(id)
        }
        subject.send(current)
        persist(current)
    }

    private func persist(_ ids: Set<Int>) {
        defaults.set(Array(ids), forKey: key)
    }

    private static func load(from defaults: UserDefaults, key: String) -> Set<Int> {
        guard let array = defaults.array(forKey: key) as? [Int] else { return [] }
        return Set(array)
    }
}
