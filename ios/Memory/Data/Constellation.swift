import Foundation

/// «Созвездие»: ваши люди — звёзды вокруг вас. Чем больше общих моментов
/// (подтверждённые встречи, переписка, комментарии, отметки на фото,
/// открытые капсулы), тем звезда ярче и ближе к центру. Считается на
/// телефоне. То же — Constellation.kt.
struct Star: Identifiable, Equatable {
    var user: User
    var score: Int
    var together: Int
    var messages: Int
    var comments: Int
    var tags: Int
    var capsules: Int
    var lastAt: Date?
    /// Место на небе: доли от −1 до 1 от центра.
    var x: Double
    var y: Double
    /// Яркость 0.25…1.
    var brightness: Double

    var id: Int { user.id }
}

enum Constellation {
    private static let together = 5, capsule = 4, tag = 3, comment = 2, messagesPerPoint = 10
    /// Золотой угол: звёзды расходятся по кругу ровно.
    private static let golden = 2.399963229728653

    static func build(meId: Int, friends: [User], posts: [Post], chats: [Chat],
                      witnessed: [WitnessedCheckIn], capsules: [MeetingCapsule]) -> [Star] {
        if friends.isEmpty { return [] }
        var raw: [Star] = friends.map { f in
            var last: Date? = nil
            func seen(_ at: Date?) { if let at, at > (last ?? .distantPast) { last = at } }
            let mine = posts.filter { $0.author.id == meId && ($0.checkIn?.witnessed.contains(f.id) ?? false) }
            mine.forEach { seen($0.createdAt) }
            let theirs = witnessed.filter { $0.authorId == f.id }
            theirs.forEach { seen($0.at) }
            var comments = 0, tags = 0
            for p in posts {
                let other: Int
                if p.author.id == meId { other = f.id } else if p.author.id == f.id { other = meId } else { continue }
                let c = p.commentList.filter { $0.author.id == other }.count
                let tg = p.media.filter { a in a.tags.contains { $0.userId == other } }.count
                if c + tg > 0 { seen(p.createdAt) }
                comments += c
                tags += tg
            }
            var messages = 0
            for c in chats where c.peer.id == f.id && !c.secret {
                messages += c.messages.count
                if let ms = c.messages.map(\.sentAt).max(), ms > 0 { seen(Date(timeIntervalSince1970: Double(ms) / 1000)) }
            }
            let opened = capsules.filter { !$0.sealed && $0.peer(meId) == f.id }
            opened.forEach { seen($0.openedAt) }
            let met = mine.count + theirs.count
            let score = met * together + opened.count * capsule + tags * tag + comments * comment + messages / messagesPerPoint
            return Star(user: f, score: score, together: met, messages: messages, comments: comments, tags: tags,
                        capsules: opened.count, lastAt: last, x: 0, y: 0, brightness: 0)
        }
        let top = max(1, raw.map(\.score).max() ?? 1)
        raw.sort { $0.score > $1.score }
        for i in raw.indices {
            let share = Double(raw[i].score) / Double(top)
            let radius = 0.92 - 0.62 * share.squareRoot()
            let angle = (Double(i) * golden + raw[i].user.hue * 0.6).truncatingRemainder(dividingBy: 2 * .pi)
            raw[i].x = radius * cos(angle)
            raw[i].y = radius * sin(angle)
            raw[i].brightness = 0.25 + 0.75 * share
        }
        return raw
    }
}
