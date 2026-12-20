import Foundation

/// «Заметки читателей»: контекст или поправка к чужой записи. Автор заметки
/// скрыт; показывают её под записью, когда достаточно людей отметили
/// «Полезно» (сервер: не меньше 3 и вдвое больше, чем «Бесполезно»).
/// Автор записи и автор заметки не оценивают. Как ReaderNotes.kt на Android.
struct ReaderNote: Equatable, Codable {
    var id: Int64
    var text: String
    var source: String = ""

    init(id: Int64, text: String, source: String = "") {
        self.id = id
        self.text = text
        self.source = source
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(Int64.self, forKey: .id) ?? 0
        text = try c.decodeIfPresent(String.self, forKey: .text) ?? ""
        source = try c.decodeIfPresent(String.self, forKey: .source) ?? ""
    }
}

/// Заметка в списке «Заметки читателей» — с оценками.
struct NoteItem: Equatable, Identifiable {
    let id: Int64
    var text: String
    var source: String
    var createdAt: Date?
    var helpful: Int
    var unhelpful: Int
    var shown: Bool
    var mine: Bool
    var canRate: Bool
    /// Моя оценка: true — полезно, false — нет, nil — не оценивал.
    var rating: Bool?
}

/// Открытый список заметок к записи.
struct NotesSheet: Equatable {
    var postId: Int64
    var items: [NoteItem] = []
    var canWrite = false
    var loading = true
    var error: String? = nil
}

enum ReaderNotes {
    static let min = 10
    static let max = 500
    static let showMin = 3

    static func parse(_ o: JSONObject) -> NoteItem {
        let r = Json.string(o, "rating")
        return NoteItem(
            id: Json.long(o, "id"), text: Json.string(o, "text"), source: Json.string(o, "source"),
            createdAt: Json.date(Json.long(o, "createdAt")),
            helpful: Json.int(o, "helpful"), unhelpful: Json.int(o, "unhelpful"), shown: Json.bool(o, "shown"),
            mine: Json.bool(o, "mine"), canRate: Json.bool(o, "canRate"),
            rating: r == "helpful" ? true : (r == "unhelpful" ? false : nil)
        )
    }

    /// Что не так с заметкой; nil — можно отправлять.
    static func problem(_ text: String, source: String) -> String? {
        let tx = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let src = source.trimmingCharacters(in: .whitespacesAndNewlines)
        if tx.count < min { return tf("Хотя бы %s знаков", min) }
        if tx.count > max { return tf("Не длиннее %s знаков", max) }
        if !src.isEmpty, src.range(of: "^https?://\\S+$", options: .regularExpression) == nil {
            return t("Источник — ссылка, начинается с https://")
        }
        return nil
    }

    /// Сайт источника для подписи: «example.org».
    static func host(_ source: String) -> String {
        guard let r = source.range(of: "://") else { return "" }
        var h = String(source[r.upperBound...])
        if let cut = h.firstIndex(where: { $0 == "/" || $0 == "?" }) { h = String(h[..<cut]) }
        return h.hasPrefix("www.") ? String(h.dropFirst(4)) : h
    }

    /// Показанные — сверху, затем по перевесу «полезно».
    static func sorted(_ items: [NoteItem]) -> [NoteItem] {
        items.sorted { a, b in
            if a.shown != b.shown { return a.shown }
            let da = a.helpful - a.unhelpful, db = b.helpful - b.unhelpful
            if da != db { return da > db }
            return a.id < b.id
        }
    }

    /// Оценка до ответа сервера: сразу видно нажатие.
    static func rated(_ n: NoteItem, _ helpful: Bool?) -> NoteItem {
        var out = n
        var h = n.helpful - (n.rating == true ? 1 : 0)
        var u = n.unhelpful - (n.rating == false ? 1 : 0)
        if helpful == true { h += 1 }
        if helpful == false { u += 1 }
        out.helpful = h
        out.unhelpful = u
        out.rating = helpful
        out.shown = h >= showMin && h >= 2 * u
        return out
    }

    /// Ошибка сервера словами: его «error», иначе — общая.
    static func errorText(_ e: Error) -> String {
        if let n = e as? NetError {
            if n.kind == .offline || n.kind == .timeout { return t("Нет связи") }
            if let data = n.message.data(using: .utf8),
               let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let msg = o["error"] as? String, !msg.isEmpty {
                return msg
            }
        }
        return t("Не получилось")
    }
}
