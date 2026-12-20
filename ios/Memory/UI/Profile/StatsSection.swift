import SwiftUI

/// Статистика автора: просмотры, отклик, подписчики; по дням и по часам; лучшие записи.
struct StatsSection: View {
    let model: AppModel

    var body: some View {
        let state = model.state
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                ForEach(AuthorStatsMath.periods, id: \.self) { d in
                    Chip(text: tf("%s дн.", d), active: state.statsDays == d) { model.loadStats(d) }
                }
            }
            .padding(.horizontal, 16)
            if let st = state.authorStats {
                if st.estimated {
                    Text(t("Без сервера просмотры не считаются — цифры примерные, по откликам на записи."))
                        .textStyle(.bodySmall, Palette.mist)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 24)
                }
                totals(st)
                StatsBars(
                    title: t("ПРОСМОТРЫ ПО ДНЯМ"), values: st.byDay,
                    labels: [tf("%s дн. назад", st.byDay.count - 1), t("сегодня")]
                )
                let best = AuthorStatsMath.bestHours(st.byHour)
                StatsBars(
                    title: t("КОГДА СМОТРЯТ"), values: st.byHour,
                    labels: ["0", "6", "12", "18", "23"],
                    footer: best.isEmpty ? nil : tf("Лучше всего публиковать в %s", best.map { "\($0):00" }.joined(separator: t(" и ")))
                )
                Text(t("ЛУЧШИЕ ЗАПИСИ")).textStyle(.label, Palette.mist)
                    .padding(.horizontal, 24).padding(.top, 8)
                if st.top.isEmpty {
                    Text(t("За этот период записей не было.")).textStyle(.bodySmall, Palette.mist).padding(.horizontal, 24)
                }
                ForEach(st.top) { p in
                    Button { model.openPost(p.id) } label: {
                        GlassCard {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(p.text.isEmpty ? (p.media > 0 ? t("Фото без подписи") : t("Запись")) : p.text)
                                    .textStyle(.bodySmall, Palette.ink).lineLimit(2)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Text(tf("👁 %s · ♥ %s · 💬 %s", p.views, p.likes, p.comments)).textStyle(.label, Palette.mist)
                            }
                            .padding(14)
                        }
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 16)
                }
            } else {
                Text(state.statsLoading ? t("Считаем…") : t("Статистики пока нет."))
                    .textStyle(.body, Palette.mist).padding(.horizontal, 24).padding(.vertical, 12)
            }
        }
    }

    private func totals(_ st: AuthorStats) -> some View {
        GlassCard {
            VStack(spacing: 12) {
                HStack {
                    figure(t("Просмотры"), st.views)
                    figure(t("Нравится"), st.likes)
                    figure(t("Комментарии"), st.comments)
                }
                HStack {
                    figure(t("Подписчики"), st.followers, extra: st.newFollowers > 0 ? "+\(st.newFollowers)" : nil)
                    figure(t("Записи"), st.posts)
                    figure(t("Отклик"), st.engagement, suffix: "%")
                }
            }
            .padding(16)
        }
        .padding(.horizontal, 16)
    }

    private func figure(_ title: String, _ value: Int, extra: String? = nil, suffix: String = "") -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .lastTextBaseline, spacing: 4) {
                Text(compact(value) + suffix).textStyle(.headline, Palette.ink)
                if let extra { Text(extra).textStyle(.label, Palette.lilac) }
            }
            Text(title).textStyle(.label, Palette.mist)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// Столбики без библиотек: высота — доля от наибольшего.
private struct StatsBars: View {
    let title: String
    let values: [Int]
    var labels: [String] = []
    var footer: String? = nil

    var body: some View {
        let top = max(1, values.max() ?? 0)
        GlassCard {
            VStack(alignment: .leading, spacing: 8) {
                Text(title).textStyle(.label, Palette.mist)
                HStack(alignment: .bottom, spacing: values.count > 40 ? 1 : 3) {
                    ForEach(Array(values.enumerated()), id: \.offset) { _, v in
                        RoundedRectangle(cornerRadius: 3)
                            .fill(v == top && v > 0 ? Palette.lilac : Palette.lilac.opacity(0.45))
                            .frame(maxWidth: .infinity)
                            .frame(height: max(2, 96 * CGFloat(v) / CGFloat(top)))
                    }
                }
                .frame(height: 96, alignment: .bottom)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(title + ": " + values.map(String.init).joined(separator: ", "))
                HStack {
                    ForEach(Array(labels.enumerated()), id: \.offset) { i, l in
                        if i > 0 { Spacer() }
                        Text(l).textStyle(.label, Palette.mist)
                    }
                }
                if let footer { Text(footer).textStyle(.bodySmall, Palette.ink) }
            }
            .padding(16)
        }
        .padding(.horizontal, 16)
    }
}
