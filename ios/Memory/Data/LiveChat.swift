import Foundation

/// Живой чат группы: общий разговор всех участников, в реальном времени.
/// id — номер сервера (у ещё не отправленного — отрицательный). То же — LiveChat.kt.
struct RoomMessage: Identifiable, Equatable {
    var id: Int64
    var communityId: Int
    var authorId: Int
    var text: String
    var sentAt: Int64
    var replyTo: Int64 = 0
    var pending: Bool = false
}

/// Открытый чат группы: сообщения по порядку и сколько участников на связи.
struct LiveRoom: Equatable {
    var communityId: Int
    var messages: [RoomMessage] = []
    var online: Int = 0
    var loading: Bool = false
    var error: String? = nil
}

enum LiveChat {
    static let maxText = 1_000
    static let keep = 300

    /// Добавить пришедшие: без повторов; своё отправленное заменяет ожидающее с тем же текстом.
    static func merge(_ room: LiveRoom, _ incoming: [RoomMessage], meId: Int) -> LiveRoom {
        if incoming.isEmpty { return room }
        var list = room.messages
        for m in incoming where !list.contains(where: { $0.id == m.id }) {
            if let i = list.firstIndex(where: { $0.pending && $0.authorId == meId && m.authorId == meId && $0.text == m.text }) {
                list[i] = m
            } else {
                list.append(m)
            }
        }
        list.sort { a, b in
            if a.pending != b.pending { return !a.pending }
            return a.pending ? a.sentAt < b.sentAt : a.id < b.id
        }
        var r = room
        r.messages = Array(list.suffix(keep))
        return r
    }

    /// Последний номер с сервера — догонять «новее чем».
    static func lastId(_ room: LiveRoom) -> Int64 { room.messages.filter { !$0.pending }.map(\.id).max() ?? 0 }

    /// Сообщение из JSON сервера.
    static func of(_ o: JSONObject) -> RoomMessage {
        _ = Directory.remember(Json.object(o, "authorInfo"))
        return RoomMessage(id: Json.long(o, "id"), communityId: Json.int(o, "community"), authorId: Directory.local(Json.int(o, "author")),
                           text: Json.string(o, "text"), sentAt: Json.long(o, "sentAt"), replyTo: Json.long(o, "replyTo"))
    }

    /// Демо: что отвечают участники группы без сервера.
    static let demoReplies = ["Отличная мысль!", "Я в деле 🙌", "А во сколько?", "Кто ещё с нами?", "Ха, согласна", "Давайте в субботу"]
}
