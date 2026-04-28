import SwiftUI

/// Mocked comments view (per spec, comments can be non-functional but UI present).
/// Comments are deterministically seeded from the video id so the same clip always
/// shows the same comments — handy for screenshots / demos.
struct CommentsSheet: View {
    let video: Video
    @Environment(\.dismiss) private var dismiss
    @State private var draft: String = ""
    @State private var locallyAdded: [MockComment] = []

    private var comments: [MockComment] {
        MockComment.seed(for: video) + locallyAdded.reversed()
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Capsule()
                    .fill(Color.white.opacity(0.25))
                    .frame(width: 38, height: 4)
                    .padding(.top, 8)

                Text("\(comments.count) comments")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.vertical, 12)

                Divider().background(Color.white.opacity(0.1))

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 18) {
                        ForEach(comments) { comment in
                            row(comment)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 16)
                }

                composer
            }
            .background(Color(white: 0.07).ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.headline)
                            .foregroundStyle(.white)
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func row(_ c: MockComment) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(c.tint)
                .frame(width: 36, height: 36)
                .overlay(
                    Text(String(c.author.prefix(1)).uppercased())
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                )

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text("@\(c.author)")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.85))
                    Text(c.relativeTime)
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.45))
                }
                Text(c.body)
                    .font(.subheadline)
                    .foregroundStyle(.white)
                HStack(spacing: 16) {
                    Label("\(c.likes)", systemImage: "heart")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))
                    Text("Reply")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.55))
                }
                .padding(.top, 2)
            }
            Spacer(minLength: 0)
        }
    }

    private var composer: some View {
        HStack(spacing: 10) {
            TextField("Add comment…",
                      text: $draft,
                      prompt: Text("Add comment…").foregroundColor(.white.opacity(0.4)))
                .textFieldStyle(.plain)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .foregroundStyle(.white)
                .background(Color.white.opacity(0.08), in: Capsule())
                .submitLabel(.send)
                .onSubmit(send)

            Button(action: send) {
                Image(systemName: "paperplane.fill")
                    .font(.headline)
                    .foregroundStyle(draft.isEmpty ? .white.opacity(0.3) : .white)
            }
            .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.black.opacity(0.6))
    }

    private func send() {
        let trimmed = draft.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        locallyAdded.append(MockComment(
            id: UUID().hashValue,
            author: "you",
            body: trimmed,
            relativeTime: "just now",
            likes: 0,
            tint: Color(hue: .random(in: 0...1), saturation: 0.6, brightness: 0.85)
        ))
        draft = ""
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}

struct MockComment: Identifiable, Hashable {
    let id: Int
    let author: String
    let body: String
    let relativeTime: String
    let likes: Int
    let tint: Color

    static func seed(for video: Video) -> [MockComment] {
        // Deterministic, seeded by video.id, so the same clip always shows the same
        // mocked thread — perfect for stable screenshots.
        var rng = SeededRandom(seed: UInt64(abs(video.id)))
        let pool: [(String, String)] = [
            ("mira", "absolutely cinematic 🤌"),
            ("dev_ops_dad", "the lighting on this is unreal"),
            ("zara", "tutorial pls 🙏"),
            ("nick.s", "saved for later"),
            ("hana", "wait who's the creator"),
            ("rohan", "this is now my comfort loop"),
            ("ellie", "60fps version when"),
            ("mike", "🔥🔥🔥"),
            ("priya", "okay but the soundtrack 😭"),
            ("kai", "stitched this with mine"),
            ("liu", "first 😎"),
            ("ben", "obsessed with this transition"),
            ("ana", "how did you film that pan"),
            ("sam", "respect the craft 👏"),
        ]
        let times = ["2m", "11m", "37m", "1h", "3h", "5h", "1d", "2d", "5d", "1w"]
        let palette: [Color] = [.pink, .orange, .yellow, .green, .mint, .teal, .blue, .indigo, .purple]

        let count = 6 + Int(rng.next() % 6)        // 6...11
        var picked = Set<Int>()
        var out: [MockComment] = []
        for _ in 0..<count {
            var idx = Int(rng.next() % UInt64(pool.count))
            while picked.contains(idx) { idx = (idx + 1) % pool.count }
            picked.insert(idx)
            let (author, body) = pool[idx]
            let likes = Int(rng.next() % 4_200)
            let timeIdx = Int(rng.next() % UInt64(times.count))
            let tintIdx = Int(rng.next() % UInt64(palette.count))
            out.append(MockComment(
                id: video.id &* 31 &+ idx,
                author: author,
                body: body,
                relativeTime: times[timeIdx],
                likes: likes,
                tint: palette[tintIdx]
            ))
        }
        return out
    }
}

/// Tiny deterministic PRNG (xorshift64) so comment seeds are stable per video id
/// without depending on system randomness.
private struct SeededRandom {
    private var state: UInt64
    init(seed: UInt64) { self.state = seed == 0 ? 0xDEADBEEF : seed }
    mutating func next() -> UInt64 {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return state
    }
}
