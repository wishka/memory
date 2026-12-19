import Foundation

/// Черновик записи: всё, что было в поле новой записи, — текст, фото и
/// видео, чек-ин, опрос, место. Хранится только на телефоне (вместе с
/// аккаунтом), на сервер не уходит. То же — Drafts.kt на Android.
struct PostDraft: Identifiable, Equatable, Codable {
    var id: Int64
    var text: String
    var media: [Attachment] = []
    var checkIn: CheckIn? = nil
    var poll: PollDraft? = nil
    var place: SharedPlace? = nil
    var savedAt: Date = Date()

    static let limit = 30

    var isEmpty: Bool { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && media.isEmpty && checkIn == nil && poll == nil }

    /// «Утром в парке…», «📷 3», «🏃 Бегаю» — строка в списке черновиков.
    var preview: String {
        let clean = text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        if !clean.isEmpty { return String(clean.prefix(80)) }
        if let c = checkIn { return "\(c.emoji) \(c.displayTitle)" }
        if let p = poll { return "📊 \(p.question)" }
        return media.isEmpty ? "" : "📷 \(media.count)"
    }
}

extension Array where Element == PostDraft {
    /// Сохранить черновик: тот же id — заменить, новые — сверху, не больше limit.
    func saved(_ d: PostDraft) -> [PostDraft] {
        if d.isEmpty { return self }
        return Array(([d] + filter { $0.id != d.id }).prefix(PostDraft.limit))
    }
}

/// Отложить можно не дальше, чем на 60 дней (столько же пропускает сервер).
let maxScheduleSeconds: TimeInterval = 60 * 24 * 60 * 60
