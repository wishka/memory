import SwiftUI

/// Число и подпись под ним: «128 ПОДПИСЧИКИ».
struct Stat: View {
    let value: Int
    let label: String

    var body: some View {
        VStack(spacing: 2) {
            Text(compact(value)).textStyle(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label.uppercased()).textStyle(.label, Palette.mist)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }
}

/// 1284 → «1,3 тыс.»: длинные числа не распирают колонку.
func compact(_ n: Int) -> String {
    if L10n.shared.english {
        let us = Locale(identifier: "en_US")
        if n >= 1_000_000 { return String(format: "%.1fM", locale: us, Double(n) / 1_000_000) }
        if n >= 10_000 { return "\(n / 1000)K" }
        if n >= 1_000 { return String(format: "%.1fK", locale: us, Double(n) / 1000) }
        return String(n)
    }
    // Корейский и японский считают десятками тысяч: 1.2만 / 1.2万, 120万
    if L10n.shared.eastAsian { return compactEastAsian(n) }
    // Русский и армянский (как на Android): формат «%.1f тыс.» — через словарь t()
    let ru = Locale(identifier: "ru_RU")
    if n >= 1_000_000 { return String(format: t("%.1f млн"), locale: ru, Double(n) / 1_000_000) }
    if n >= 10_000 { return tf("%s тыс.", n / 1000) }
    if n >= 1_000 { return String(format: t("%.1f тыс."), locale: ru, Double(n) / 1000) }
    return String(n)
}

/// 12345 → «1.2만», 123456 → «12만», 1284 → «1,284»; по-японски — 万.
private func compactEastAsian(_ n: Int) -> String {
    let man = L10n.shared.korean ? "만" : "万"
    let us = Locale(identifier: "en_US")
    if n >= 100_000 { return "\(n / 10_000)" + man }
    if n >= 10_000 {
        var text = String(format: "%.1f", locale: us, Double(n) / 10_000)
        if text.hasSuffix(".0") { text.removeLast(2) }
        return text + man
    }
    let f = NumberFormatter()
    f.locale = us
    f.numberStyle = .decimal
    f.groupingSeparator = ","
    return f.string(from: NSNumber(value: n)) ?? String(n)
}

/// Строка сведения: значок, подпись и значение. Пустое значение не показывается.
struct InfoRow: View {
    let icon: LineIcon
    let label: String
    let value: String

    var body: some View {
        if !value.trimmingCharacters(in: .whitespaces).isEmpty {
            HStack(spacing: 12) {
                Glyph(kind: icon, color: Palette.lilac, size: 20)
                Text(label).textStyle(.bodySmall, Palette.mist)
                Spacer(minLength: 8)
                Text(value).textStyle(.body)
                    .multilineTextAlignment(.trailing)
            }
            .padding(.vertical, 6)
        }
    }
}

/// Сведения о человеке: город, день рождения, сайт, «в Memory с».
struct UserInfo: View {
    let user: User

    var body: some View {
        VStack(spacing: 0) {
            InfoRow(icon: .pin, label: t("Город"), value: user.city)
            InfoRow(icon: .gift, label: t("День рождения"), value: user.birthday)
            InfoRow(icon: .link, label: t("Сайт"), value: user.website)
            InfoRow(icon: .calendar, label: t("В Memory с"), value: user.joined)
        }
    }
}

/// Интересы метками-капсулами.
struct InterestChips: View {
    let interests: [String]

    var body: some View {
        if !interests.isEmpty {
            FlowLayout(spacing: 8) {
                ForEach(interests, id: \.self) { Chip(text: t($0)) }
            }
        }
    }
}
