import SwiftUI
import WidgetKit

// Виджеты Memory на домашнем экране iPhone (то же — widget/Widgets.kt на
// Android). Данные — снимок, который приложение кладёт в общую группу
// (Memory/Data/WidgetData.swift); здесь его копия формата: у расширения
// нет кода приложения. Тексты и подписи — уже на языке интерфейса.

private let appGroup = "group.ru.wishka.memory"

/// Строка расширения на языке телефона (MemoryWidgets/<язык>.lproj/Localizable.strings):
/// ключ — русская строка, как в словарях приложения. Нужна там, где снимка
/// от приложения ещё нет: галерея виджетов и первый запуск до входа.
private func loc(_ ru: String) -> String { NSLocalizedString(ru, comment: "") }

/// Снимок от приложения — тот же JSON, что пишет WidgetData.publish.
struct Snapshot: Codable {
    struct Friend: Codable {
        var emoji: String
        var name: String
        var line: String
        var at: Int64
        var postId: Int64
        var hue: Double
    }

    struct Goal: Codable {
        var emoji: String
        var title: String
        var progress: Double
        var total: String
        var mine: String
    }

    struct Cache: Codable {
        var title: String
        var hint: String
        var meters: Double
        var distance: String
    }

    var friends: [Friend] = []
    var goal: Goal?
    var cache: Cache?
    var witnessWaiting: Int = 0
    var updatedAt: Int64 = 0
    var lang: String = "ru"
    var labels: [String: String] = [:]

    static func load() -> Snapshot {
        guard let data = UserDefaults(suiteName: appGroup)?.data(forKey: "widgets"),
              let s = try? JSONDecoder().decode(Snapshot.self, from: data) else { return Snapshot() }
        return s
    }

    /// Подпись от приложения; нет снимка (ещё не входили) — на языке телефона.
    func label(_ key: String, _ fallback: String) -> String { labels[key] ?? loc(fallback) }

    /// «5 мин назад» на языке приложения.
    func ago(_ ms: Int64, now: Date) -> String {
        let f = RelativeDateTimeFormatter()
        f.locale = Locale(identifier: lang)
        f.unitsStyle = .abbreviated
        return f.localizedString(for: Date(timeIntervalSince1970: Double(ms) / 1000), relativeTo: now)
    }
}

struct MemoryEntry: TimelineEntry {
    let date: Date
    let snapshot: Snapshot
}

/// Один поставщик на все три виджета: снимок не зависит от вида виджета.
/// Приложение само просит перерисовать (WidgetCenter), а раз в полчаса
/// виджет обновляется, чтобы «5 мин назад» не застывало.
struct MemoryProvider: TimelineProvider {
    func placeholder(in context: Context) -> MemoryEntry { MemoryEntry(date: Date(), snapshot: .sample) }

    func getSnapshot(in context: Context, completion: @escaping (MemoryEntry) -> Void) {
        let s = Snapshot.load()
        completion(MemoryEntry(date: Date(), snapshot: context.isPreview && s.friends.isEmpty ? .sample : s))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MemoryEntry>) -> Void) {
        let now = Date()
        let entry = MemoryEntry(date: now, snapshot: Snapshot.load())
        completion(Timeline(entries: [entry], policy: .after(now.addingTimeInterval(30 * 60))))
    }
}

extension Snapshot {
    /// Пример для галереи виджетов.
    static var sample: Snapshot {
        let now = Int64(Date().timeIntervalSince1970 * 1000)
        return Snapshot(
            friends: [
                Friend(emoji: "🏃", name: loc("Вера"), line: loc("Бегаю · Набережная · 6 км"), at: now - 4 * 60_000, postId: 0, hue: 0.8),
                Friend(emoji: "🎬", name: loc("Марк"), line: loc("Смотрю фильм · Дюна"), at: now - 50 * 60_000, postId: 0, hue: 0.6),
                Friend(emoji: "📷", name: loc("Алина"), line: loc("Небо как акварель"), at: now - 3 * 3_600_000, postId: 0, hue: 0.9),
            ],
            goal: Goal(emoji: "🏃", title: loc("Вместе пробежим 1 000 000 км"), progress: 0.41, total: loc("412 300 / 1 000 000 км"), mine: loc("Ваш вклад: 42 км")),
            cache: Cache(title: loc("Под старым дубом"), hint: loc("Ищите у скамейки"), meters: 350, distance: loc("350 м"))
        )
    }
}

// MARK: - Цвета (как Palette в приложении)

private enum Night {
    static let ink = Color(red: 0.929, green: 0.902, blue: 0.961)
    static let mist = Color(red: 0.612, green: 0.576, blue: 0.722)
    static let lilac = Color(red: 0.737, green: 0.573, blue: 0.804)
    static let orchid = Color(red: 0.518, green: 0.298, blue: 0.678)
    static let ocean = Color(red: 0.098, green: 0.337, blue: 0.6)
    static let pink = Color(red: 1, green: 0.62, blue: 0.871)
    static let background = LinearGradient(
        colors: [Color(red: 0.235, green: 0.173, blue: 0.349), Color(red: 0.059, green: 0.082, blue: 0.227)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
}

// MARK: - «Свежее от друзей»

struct FriendsView: View {
    let entry: MemoryEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let s = entry.snapshot
        let rows = Array(s.friends.prefix(family == .systemSmall ? 1 : 3))
        VStack(alignment: .leading, spacing: 8) {
            Text(s.label("friends", "Свежее от друзей")).font(.caption.bold()).foregroundStyle(Night.lilac).lineLimit(1)
            if rows.isEmpty {
                Text(s.label("empty", "Пока тихо — друзья ещё ничего не выложили")).font(.footnote).foregroundStyle(Night.mist)
                Spacer(minLength: 0)
            } else {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, f in
                    Link(destination: URL(string: "memory://post/\(f.postId)")!) {
                        HStack(spacing: 10) {
                            Text(f.emoji).font(.system(size: 16))
                                .frame(width: 32, height: 32)
                                .background(Circle().fill(LinearGradient(colors: [Night.orchid, Night.ocean], startPoint: .topLeading, endPoint: .bottomTrailing)))
                            VStack(alignment: .leading, spacing: 1) {
                                Text("\(f.name) · \(s.ago(f.at, now: entry.date))").font(.caption2).foregroundStyle(Night.mist).lineLimit(1)
                                Text(f.line).font(.footnote).foregroundStyle(Night.ink).lineLimit(family == .systemSmall ? 3 : 1)
                            }
                        }
                    }
                }
                Spacer(minLength: 0)
            }
            if s.witnessWaiting > 0 && family != .systemSmall {
                Text(s.labels["witness"] ?? "🤝 \(s.witnessWaiting)").font(.caption2).foregroundStyle(Night.pink).lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct FriendsWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ru.wishka.memory.friends", provider: MemoryProvider()) { entry in
            FriendsView(entry: entry).containerBackground(Night.background, for: .widget)
        }
        .configurationDisplayName(loc("Memory · друзья"))
        .description(loc("Свежие записи и чек-ины друзей"))
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

// MARK: - «Общая цель»

struct GoalView: View {
    let entry: MemoryEntry

    var body: some View {
        let s = entry.snapshot
        VStack(alignment: .leading, spacing: 8) {
            if let g = s.goal {
                HStack(alignment: .top, spacing: 6) {
                    Text(g.emoji).font(.title3)
                    Text(g.title).font(.subheadline.bold()).foregroundStyle(Night.ink).lineLimit(2)
                }
                Spacer(minLength: 0)
                ProgressView(value: min(1, max(0, g.progress))).tint(Night.lilac)
                Text(g.total).font(.caption).foregroundStyle(Night.lilac).lineLimit(1).minimumScaleFactor(0.7)
                Text(g.mine).font(.caption2).foregroundStyle(Night.mist).lineLimit(1)
            } else {
                Text("🎯").font(.title2)
                Text(s.label("noGoal", "Общие цели — во вкладке «Вместе»")).font(.footnote).foregroundStyle(Night.mist)
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct GoalWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ru.wishka.memory.goal", provider: MemoryProvider()) { entry in
            GoalView(entry: entry).containerBackground(Night.background, for: .widget)
        }
        .configurationDisplayName(loc("Memory · цель"))
        .description(loc("Общая цель «Вместе» и ваш вклад"))
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - «Клад рядом»

struct CacheView: View {
    let entry: MemoryEntry

    var body: some View {
        let s = entry.snapshot
        VStack(alignment: .leading, spacing: 4) {
            Text(s.labels["cache"] ?? "💎 " + loc("Клад рядом")).font(.caption.bold()).foregroundStyle(Night.lilac).lineLimit(1)
            if let c = s.cache {
                Text(c.distance).font(.title.bold()).foregroundStyle(Night.ink).lineLimit(1).minimumScaleFactor(0.6)
                Text(c.title).font(.footnote).foregroundStyle(Night.ink).lineLimit(1)
                Text(c.hint).font(.caption2).foregroundStyle(Night.mist).lineLimit(2)
            } else {
                Text(s.label("noCache", "Рядом кладов нет — спрячьте свой")).font(.footnote).foregroundStyle(Night.mist)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct CacheWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ru.wishka.memory.cache", provider: MemoryProvider()) { entry in
            CacheView(entry: entry).containerBackground(Night.background, for: .widget)
        }
        .configurationDisplayName(loc("Memory · клад"))
        .description(loc("Ближайший клад рядом с вами"))
        .supportedFamilies([.systemSmall])
    }
}

@main
struct MemoryWidgets: WidgetBundle {
    var body: some Widget {
        FriendsWidget()
        GoalWidget()
        CacheWidget()
    }
}
