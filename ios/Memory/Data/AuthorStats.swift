import Foundation

/// Статистика автора за период: просмотры (один человек — один просмотр),
/// «нравится», комментарии, новые подписчики; по дням и по часам; лучшие
/// записи. С сервера — точная; без сервера — примерная, по записям на телефоне.
struct AuthorStats: Equatable {
    var days: Int
    var posts: Int
    var views: Int
    var likes: Int
    var comments: Int
    var followers: Int
    var newFollowers: Int
    /// Просмотры по дням, от старого к новому.
    var byDay: [Int]
    /// Просмотры по часам (местное время), 0…23.
    var byHour: [Int]
    var top: [TopPost]
    /// Примерная (демо, без сервера).
    var estimated: Bool = false

    /// Сколько откликов на просмотр, в процентах.
    var engagement: Int { views == 0 ? 0 : min(999, (likes + comments) * 100 / views) }
}

struct TopPost: Equatable, Identifiable {
    let id: Int64
    var text: String
    var createdAt: Date
    var views: Int
    var likes: Int
    var comments: Int
    var media: Int = 0
}

enum AuthorStatsMath {
    static let periods = [7, 30, 90]

    /// Два лучших часа (местных): когда чаще всего смотрят. Пусто — данных нет.
    static func bestHours(_ byHour: [Int]) -> [Int] {
        Array(byHour.enumerated().filter { $0.element > 0 }
            .sorted { $0.element != $1.element ? $0.element > $1.element : $0.offset < $1.offset }
            .prefix(2).map(\.offset)).sorted()
    }

    /// Часы сервера (UTC) — в местные: сдвиг на offsetHours.
    static func shiftHours(_ utc: [Int], offsetHours: Int) -> [Int] {
        (0..<24).map { h in
            let i = ((h - offsetHours) % 24 + 24) % 24
            return i < utc.count ? utc[i] : 0
        }
    }

    static func parse(_ o: JSONObject, offsetHours: Int) -> AuthorStats {
        let top = Json.objects(o, "top").map { p in
            TopPost(id: Json.long(p, "id"), text: Json.string(p, "text"),
                    createdAt: Json.date(Json.long(p, "createdAt")) ?? Date(),
                    views: Json.int(p, "views"), likes: Json.int(p, "likes"), comments: Json.int(p, "comments"),
                    media: Json.int(p, "media"))
        }
        return AuthorStats(
            days: Json.int(o, "days", 7), posts: Json.int(o, "posts"), views: Json.int(o, "views"),
            likes: Json.int(o, "likes"), comments: Json.int(o, "comments"),
            followers: Json.int(o, "followers"), newFollowers: Json.int(o, "newFollowers"),
            byDay: Json.ints(o, "byDay"), byHour: shiftHours(Json.ints(o, "byHour"), offsetHours: offsetHours), top: top
        )
    }

    /// Без сервера: свои записи за период; просмотров на телефоне нет — оцениваем
    /// по откликам (стабильно для одной и той же записи), отмечаем «примерно».
    static func estimate(_ posts: [Post], meId: Int, followers: Int, days: Int, now: Date) -> AuthorStats {
        let day: TimeInterval = 24 * 60 * 60
        let since = now.addingTimeInterval(-Double(days) * day)
        func at(_ p: Post) -> Date { p.createdAt ?? now.addingTimeInterval(-Double(p.minutesAgo) * 60) }
        let mine = posts.filter { $0.author.id == meId && $0.publishAt == nil && at($0) >= since }
        func views(_ p: Post) -> Int { p.likes * 6 + p.comments * 4 + 10 + Int(abs(p.id % 25)) }
        var byDay = Array(repeating: 0, count: days)
        var byHour = Array(repeating: 0, count: 24)
        let cal = Calendar.current
        for p in mine {
            let v = views(p)
            let d = min(days - 1, max(0, Int(at(p).timeIntervalSince(since) / day)))
            byDay[d] += v
            // Смотрят в первые часы после публикации — раскладываем на три часа
            let h = cal.component(.hour, from: at(p))
            byHour[h] += v / 2
            byHour[(h + 1) % 24] += v / 3
            byHour[(h + 2) % 24] += v - v / 2 - v / 3
        }
        let top = mine.sorted { views($0) + 5 * $0.likes + 8 * $0.comments > views($1) + 5 * $1.likes + 8 * $1.comments }
            .prefix(5).map { TopPost(id: $0.id, text: String($0.text.prefix(120)), createdAt: at($0), views: views($0), likes: $0.likes, comments: $0.comments, media: $0.media.count) }
        return AuthorStats(days: days, posts: mine.count, views: mine.map(views).reduce(0, +),
                           likes: mine.map(\.likes).reduce(0, +), comments: mine.map(\.comments).reduce(0, +),
                           followers: followers, newFollowers: 0, byDay: byDay, byHour: byHour, top: Array(top), estimated: true)
    }
}
