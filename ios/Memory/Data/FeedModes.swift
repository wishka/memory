import Foundation

/// Какую ленту смотреть: «Друзья» — по времени; «Для вас» — друзья и
/// интересное, ближние и обсуждаемые выше; свои ленты — по правилам.
/// У каждой записи — «Почему я это вижу». То же — FeedModes.kt.
enum FeedChoice: Equatable {
    case friends
    case forYou
    case custom(Int64)

    var key: String {
        switch self {
        case .friends: return "friends"
        case .forYou: return "foryou"
        case .custom(let id): return "custom:\(id)"
        }
    }

    static func of(_ key: String) -> FeedChoice {
        if key == "foryou" { return .forYou }
        if key.hasPrefix("custom:"), let id = Int64(key.dropFirst("custom:".count)) { return .custom(id) }
        return .friends
    }
}

/// Тип записи для правил своей ленты.
enum PostFilter: String, CaseIterable, Codable {
    case photos, checkins, polls, series, text

    var title: String {
        switch self {
        case .photos: return "Фото и видео"
        case .checkins: return "Чек-ины"
        case .polls: return "Опросы"
        case .series: return "Серии"
        case .text: return "Только текст"
        }
    }

    func matches(_ p: Post) -> Bool {
        switch self {
        case .photos: return p.media.contains { $0.kind != .document }
        case .checkins: return p.checkIn != nil
        case .polls: return p.poll != nil
        case .series: return p.series != nil
        case .text: return p.media.isEmpty && p.checkIn == nil && p.poll == nil && !p.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }
}

/// Своя лента: кто (пусто — все), какие записи (пусто — любые), теги (пусто — любые).
struct CustomFeed: Identifiable, Equatable, Codable {
    var id: Int64
    var name: String
    var people: Set<Int> = []
    var kinds: Set<PostFilter> = []
    var tags: Set<String> = []

    func matches(_ p: Post) -> Bool {
        (people.isEmpty || people.contains(p.author.id))
            && (kinds.isEmpty || kinds.contains { $0.matches(p) })
            && (tags.isEmpty || tags.contains { FeedRank.hasTag(p, $0) })
    }
}

enum FeedRank {
    static let maxFeeds = 8
    static let maxName = 30

    static func ageMinutes(_ p: Post, now: Date) -> Double {
        if let at = p.createdAt { return max(0, now.timeIntervalSince(at) / 60) }
        return Double(p.minutesAgo)
    }

    /// «#горы» в тексте — без регистра, тег без «#».
    static func hasTag(_ p: Post, _ tag: String) -> Bool {
        var clean = tag.trimmingCharacters(in: .whitespaces).lowercased()
        if clean.hasPrefix("#") { clean.removeFirst() }
        if clean.isEmpty { return false }
        let text = p.text.lowercased()
        guard let re = try? NSRegularExpression(pattern: "#([\\p{L}\\p{N}_]+)") else { return false }
        let range = NSRange(text.startIndex..., in: text)
        return re.matches(in: text, range: range).contains { m in
            Range(m.range(at: 1), in: text).map { String(text[$0]) == clean } ?? false
        }
    }

    /// Теги из строки «горы, #море кофе» → {горы, море, кофе}.
    static func parseTags(_ text: String) -> Set<String> {
        let parts = text.components(separatedBy: CharacterSet(charactersIn: ", \n"))
            .map { s -> String in
                var x = s.trimmingCharacters(in: .whitespaces).lowercased()
                if x.hasPrefix("#") { x.removeFirst() }
                return x
            }
            .filter { !$0.isEmpty }
        return Set(parts.prefix(10))
    }

    /// Вес записи в «Для вас»: свежесть (~сутки), отклик и близость автора.
    static func score(_ p: Post, now: Date, closeness: [Int: Double], friend: Bool) -> Double {
        let fresh = exp(-ageMinutes(p, now: now) / (60 * 24))
        let buzz = 1 + 0.08 * Double(p.likes) + 0.2 * Double(p.comments)
        let close = 1 + 1.5 * (closeness[p.author.id] ?? 0)
        return fresh * buzz * close * (friend ? 1.6 : 1)
    }

    static func forYou(_ feed: [Post], explore: [Post], following: Set<Int>, closeness: [Int: Double], now: Date) -> [Post] {
        var seen = Set<Int64>()
        return (feed + explore).filter { seen.insert($0.id).inserted }
            .map { ($0, score($0, now: now, closeness: closeness, friend: following.contains($0.author.id))) }
            .sorted { $0.1 > $1.1 }
            .map(\.0)
    }

    static func custom(_ feed: [Post], explore: [Post], _ f: CustomFeed) -> [Post] {
        var seen = Set<Int64>()
        return (feed + explore).filter { seen.insert($0.id).inserted && f.matches($0) }
    }

    /// Близость из «Созвездия»: яркость звезды (только с общими моментами).
    static func closeness(_ stars: [Star]) -> [Int: Double] {
        Dictionary(uniqueKeysWithValues: stars.filter { $0.score > 0 }.map { ($0.user.id, $0.brightness) })
    }

    /// «Почему я это вижу»: короткие причины.
    static func why(_ p: Post, choice: FeedChoice, meId: Int, following: Set<Int>, closeness: [Int: Double],
                    custom: CustomFeed?, feedMark: Date?, now: Date) -> [String] {
        let name = p.author.name
        if p.author.id == meId { return [t("Это ваша запись")] }
        let friend = following.contains(p.author.id)
        var out: [String] = []
        switch choice {
        case .friends:
            out.append(tf("Вы подписаны на %s", name))
            out.append(t("Лента «Друзья» — по времени, новые сверху"))
            if let mark = feedMark, let at = p.createdAt, at > mark { out.append(t("Новое с прошлого раза")) }
        case .forYou:
            out.append(friend ? tf("Вы подписаны на %s", name) : t("Популярно у других людей на сервере"))
            let c = closeness[p.author.id] ?? 0
            if c >= 0.6 { out.append(tf("%s — среди самых близких в вашем «Созвездии»", name)) }
            else if c > 0 { out.append(tf("У вас с %s есть общие моменты", name)) }
            if p.likes >= 5 { out.append(tf("Многим понравилось: %s", p.likes)) }
            if p.comments >= 3 { out.append(tf("Обсуждают: комментариев %s", p.comments)) }
            if ageMinutes(p, now: now) < 24 * 60 { out.append(t("Свежая запись")) }
        case .custom:
            if let custom {
                out.append(tf("Подходит под ленту «%s»", custom.name))
                if custom.people.contains(p.author.id) { out.append(tf("%s — в списке людей этой ленты", name)) }
                for k in PostFilter.allCases where custom.kinds.contains(k) && k.matches(p) {
                    out.append(tf("Тип записи: %s", t(k.title)))
                }
                for tag in custom.tags.sorted() where hasTag(p, tag) { out.append(tf("Есть тег #%s", tag)) }
            }
        }
        return out
    }
}
