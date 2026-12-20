import Foundation

/// «Мгновения»: короткая мысль на сутки — «Еду к морю 🌊». Видна над чатами
/// у тех, кто на вас подписан. Одна на человека. То же — Moments.kt.
struct Moment: Equatable, Codable {
    var userId: Int
    var text: String
    var emoji: String = ""
    var createdAt: Date
}

enum Moments {
    static let ttl: TimeInterval = 24 * 60 * 60
    static let maxText = 60
    static let maxEmoji = 8

    /// Живые: моложе суток, свежие первыми, по одному на человека.
    static func active(_ list: [Moment], now: Date) -> [Moment] {
        var seen = Set<Int>()
        return list.filter { now.timeIntervalSince($0.createdAt) < ttl }
            .sorted { $0.createdAt > $1.createdAt }
            .filter { seen.insert($0.userId).inserted }
    }

    /// Мгновение как строка: «🌊 Еду к морю».
    static func title(_ m: Moment) -> String {
        [m.emoji, m.text].filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.joined(separator: " ")
    }

    /// Ответ в переписку: цитата мгновения и сам ответ.
    static func reply(_ m: Moment, _ text: String) -> String {
        "↩ «\(title(m))»\n\(text.trimmingCharacters(in: .whitespacesAndNewlines))"
    }

    /// Демо: что «думают» друзья без сервера.
    static func demo(_ now: Date) -> [Moment] {
        [
            Moment(userId: 2, text: "Снимаю звёзды до утра", emoji: "🔭", createdAt: now.addingTimeInterval(-40 * 60)),
            Moment(userId: 4, text: "Кто на выставку в субботу?", emoji: "🎨", createdAt: now.addingTimeInterval(-3 * 3600)),
            Moment(userId: 6, text: "Плёнка проявлена!", emoji: "🎞️", createdAt: now.addingTimeInterval(-9 * 3600)),
        ]
    }
}
