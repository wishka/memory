import Foundation
import WidgetKit

/// Что показывают виджеты на домашнем экране (то же — Widgets.kt на Android).
/// Приложение собирает снимок при каждом сохранении состояния и кладёт его
/// в общую с виджетами группу (App Group): виджет читает его без запуска
/// приложения. Тексты — уже на языке интерфейса, вместе с подписями
/// (labels): у виджета нет словарей приложения.
///  - «Свежее от друзей» — три последних записи и чек-ина друзей;
///  - «Общая цель» — шкала цели «Вместе», где вы участвуете, и ваш вклад;
///  - «Клад рядом» — ближайший ненайденный клад.
struct WidgetData: Codable, Equatable {
    struct Friend: Codable, Equatable {
        var emoji: String
        var name: String
        var line: String
        /// Когда, мс с 1970 — как у Android.
        var at: Int64
        var postId: Int64
        var hue: Double
    }

    struct Goal: Codable, Equatable {
        var emoji: String
        var title: String
        var progress: Double
        var total: String
        var mine: String
    }

    struct Cache: Codable, Equatable {
        var title: String
        var hint: String
        var meters: Double
        /// «350 м» — уже на языке интерфейса.
        var distance: String
    }

    var friends: [Friend] = []
    var goal: Goal?
    var cache: Cache?
    /// Сколько чек-инов ждут «были вместе?».
    var witnessWaiting: Int = 0
    var updatedAt: Int64 = 0
    /// Язык интерфейса (ru, en, hy, ko, ja) — для «5 мин назад» в виджете.
    var lang: String = "ru"
    /// Подписи виджетов на языке интерфейса.
    var labels: [String: String] = [:]

    static let friendsCount = 3
    /// Общая с виджетами группа: и в Memory.entitlements, и в MemoryWidgets.entitlements.
    static let appGroup = "group.ru.wishka.memory"
    static let key = "widgets"

    /// Снимок из состояния: лента (свои и друзей), друзья, «Вместе», сколько ждут подтверждения.
    static func build(meId: Int, feed: [Post], friendIds: Set<Int>, together: TogetherState, witnessWaiting: Int, now: Date) -> WidgetData {
        let nowMs = Json.ms(now)
        let friends: [Friend] = feed
            .filter { $0.author.id != meId && friendIds.contains($0.author.id) }
            .map { p -> (Post, Int64) in (p, p.createdAt.map { Json.ms($0) } ?? (nowMs - Int64(p.minutesAgo) * 60_000)) }
            .sorted { $0.1 > $1.1 }
            .prefix(friendsCount)
            .map { pair -> Friend in
                let (p, at) = pair
                return Friend(emoji: emojiOf(p), name: p.author.firstName, line: lineOf(p), at: at, postId: p.id, hue: p.author.hue)
            }
        // Цель: где вы участвуете; ни одной — самая живая из всех
        let g = together.goals.filter(\.joined).max { $0.mine < $1.mine } ?? together.goals.max { $0.participants < $1.participants }
        let goal = g.map { g in
            Goal(
                emoji: g.emoji, title: g.title, progress: g.progress,
                total: "\(amountNumber(g.total.rounded())) / \(amountNumber(g.target)) \(g.unit)".trimmingCharacters(in: .whitespaces),
                mine: g.mine > 0
                    ? tf("Ваш вклад: %s", "\(amountNumber((g.mine * 10).rounded() / 10)) \(g.unit)".trimmingCharacters(in: .whitespaces))
                    : t("Присоединяйтесь — шкала общая")
            )
        }
        let near = together.caches.filter { !$0.foundByMe }.min { $0.at.distance(to: together.anchor) < $1.at.distance(to: together.anchor) }
        let cache = near.map { c -> Cache in
            let m = c.at.distance(to: together.anchor)
            return Cache(title: c.title, hint: c.hint, meters: m, distance: distanceTitle(m))
        }
        return WidgetData(
            friends: Array(friends), goal: goal, cache: cache, witnessWaiting: witnessWaiting, updatedAt: nowMs,
            lang: L10n.shared.lang.rawValue,
            labels: [
                "friends": t("Свежее от друзей"),
                "empty": t("Пока тихо — друзья ещё ничего не выложили"),
                "witness": "🤝 " + tf("Ждут подтверждения: %s", witnessWaiting),
                "noGoal": t("Общие цели — во вкладке «Вместе»"),
                "cache": "💎 " + t("Клад рядом"),
                "noCache": t("Рядом кладов нет — спрячьте свой"),
            ]
        )
    }

    private static func emojiOf(_ p: Post) -> String {
        if let c = p.checkIn { return c.emoji }
        if p.media.contains(where: { $0.kind == .video }) { return "🎬" }
        if !p.media.isEmpty { return "📷" }
        if p.poll != nil { return "📊" }
        return "✦"
    }

    /// «Бегаю · 6 км», «Дюна», «Сегодня небо было…».
    private static func lineOf(_ p: Post) -> String {
        if let c = p.checkIn {
            let what = [c.subject, c.amountTitle].filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.joined(separator: " · ")
            return what.isEmpty ? c.displayTitle : "\(c.displayTitle) · \(what)"
        }
        let text = p.text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        if !text.isEmpty { return String(text.prefix(80)) }
        return p.media.isEmpty ? t("Новая запись") : t("Новое фото")
    }

    // MARK: - Общая папка с виджетами

    /// Сохранить и перерисовать виджеты — только если что-то поменялось (кроме времени снимка).
    static func publish(_ data: WidgetData) {
        guard let defaults = UserDefaults(suiteName: appGroup) else { return }
        var same = data
        if let old = defaults.data(forKey: key), let prev = try? JSONDecoder().decode(WidgetData.self, from: old) {
            same.updatedAt = prev.updatedAt
            if same == prev { return }
        }
        guard let bytes = try? JSONEncoder().encode(data) else { return }
        defaults.set(bytes, forKey: key)
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Вышли из аккаунта: на домашнем экране не должно остаться записей друзей.
    static func clear() {
        UserDefaults(suiteName: appGroup)?.removeObject(forKey: key)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
