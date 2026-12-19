import Foundation

/// «Лента с концом»: лента не бесконечная. Сверху — новое с прошлого
/// раза, потом честная отметка «Новое закончилось ✦», а то, что вы уже
/// видели, свёрнуто под кнопкой. То же — FeedEnd.kt на Android.
enum FeedEnd {
    /// Разделить ленту: новое (свежее отметки) и уже виденное, порядок
    /// сохраняется. Свои записи новыми не считаются. mark == nil — первый
    /// раз: отметки ещё нет, всё «новое».
    static func split(_ posts: [Post], mark: Date?, meId: Int) -> (fresh: [Post], seen: [Post]) {
        guard let mark else { return (posts, []) }
        var fresh: [Post] = []
        var seen: [Post] = []
        for p in posts {
            if p.author.id != meId && (p.createdAt ?? .distantPast) > mark { fresh.append(p) } else { seen.append(p) }
        }
        return (fresh, seen)
    }

    /// Дочитали до отметки: самая свежая запись ленты — уже виденная.
    static func seenAt(_ posts: [Post], before: Date?) -> Date? {
        let newest = posts.compactMap(\.createdAt).max()
        switch (before, newest) {
        case let (b?, n?): return max(b, n)
        case let (b, n): return b ?? n
        }
    }
}
