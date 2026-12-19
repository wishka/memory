import Foundation

/// «Продолжение следует»: запись — часть серии («Дом у озера», часть 2).
/// id — номер первой части; part — номер этой. following — читатель ждёт
/// продолжения. То же — Series.kt на Android.
struct SeriesRef: Equatable, Codable {
    var id: Int64
    var title: String
    var part: Int
    var following: Bool = false
}

enum Series {
    /// Длина названия (столько же пропускает сервер).
    static let maxTitle = 60

    /// Мои серии — по последней части, свежие сверху.
    static func mine(_ posts: [Post], meId: Int) -> [SeriesRef] {
        var last: [Int64: SeriesRef] = [:]
        for p in posts where p.author.id == meId {
            guard let s = p.series else { continue }
            if (last[s.id]?.part ?? 0) < s.part { last[s.id] = s }
        }
        return last.values.sorted { $0.id > $1.id }
    }

    /// Следующая часть своей серии; не моя или нет такой — nil.
    static func next(_ posts: [Post], meId: Int, id: Int64) -> SeriesRef? {
        guard var s = mine(posts, meId: meId).first(where: { $0.id == id }) else { return nil }
        s.part += 1
        s.following = false
        return s
    }

    /// Новая серия: первая часть, номер — номер записи. Пустое название — без серии.
    static func start(_ postId: Int64, title: String) -> SeriesRef? {
        let clean = String(title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxTitle))
        return clean.isEmpty ? nil : SeriesRef(id: postId, title: clean, part: 1)
    }

    /// Части серии по порядку (что есть на телефоне).
    static func parts(_ posts: [Post], id: Int64) -> [Post] {
        var seen = Set<Int64>()
        return posts.filter { $0.series?.id == id && seen.insert($0.id).inserted }
            .sorted { ($0.series?.part ?? 0) < ($1.series?.part ?? 0) }
    }

    /// Новые части серий, которых я жду: known — до какой части уже сказали.
    static func fresh(_ posts: [Post], meId: Int, known: [Int64: Int]) -> (posts: [Post], known: [Int64: Int]) {
        let out = posts.filter { p in
            guard let s = p.series, p.author.id != meId, let k = known[s.id] else { return false }
            return s.part > k
        }.sorted { ($0.series?.part ?? 0) < ($1.series?.part ?? 0) }
        if out.isEmpty { return ([], known) }
        var next = known
        for p in out { if let s = p.series { next[s.id] = max(next[s.id] ?? 0, s.part) } }
        return (out, next)
    }
}
