import Foundation

/// Правка записи после публикации: какие вложения остались, в каком
/// порядке (первое — обложка) и с какими подписями. То же — PostEdit.kt.
enum PostEdit {
    /// Подпись к одному фото (столько же пропускает сервер).
    static let maxCaption = 200

    /// Что останется: только бывшие вложения, в порядке edited, подписи — из edited (обрезанные).
    static func kept(_ original: [Attachment], _ edited: [Attachment]) -> [Attachment] {
        var seen = Set<String>()
        return edited.compactMap { e in
            guard seen.insert(e.id).inserted, var a = original.first(where: { $0.id == e.id }) else { return nil }
            a.caption = String(e.caption.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxCaption))
            return a
        }
    }

    /// Сдвинуть вложение на шаг (−1 — левее, +1 — правее).
    static func move(_ list: [Attachment], id: String, by: Int) -> [Attachment] {
        guard let i = list.firstIndex(where: { $0.id == id }), list.indices.contains(i + by) else { return list }
        var out = list
        out.insert(out.remove(at: i), at: i + by)
        return out
    }

    /// Сделать обложкой: в начало карусели.
    static func cover(_ list: [Attachment], id: String) -> [Attachment] {
        guard let a = list.first(where: { $0.id == id }) else { return list }
        return [a] + list.filter { $0.id != id }
    }

    /// Подписать: текст подписи к одному вложению.
    static func caption(_ list: [Attachment], id: String, text: String) -> [Attachment] {
        list.map { a in
            guard a.id == id else { return a }
            var x = a
            x.caption = String(text.prefix(maxCaption))
            return x
        }
    }
}
