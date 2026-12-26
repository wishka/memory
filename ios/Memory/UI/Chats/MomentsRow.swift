import SwiftUI

/// «Мгновения» над чатами: своё (нажать — написать или сменить) и друзей —
/// облачко с мыслью над аватаром; нажать — прочитать и ответить в личку.
/// То же — MomentsRow.kt.
struct MomentsRow: View {
    let model: AppModel
    @State private var editing = false
    @State private var open: MomentOpen?

    private struct MomentOpen: Identifiable {
        let moment: Moment
        let person: User
        var id: Int { moment.userId }
    }

    var body: some View {
        let state = model.state
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 14) {
                bubble(state.me, state.myMomentShown.map(Moments.title) ?? "+ " + t("Мгновение"), mine: true) { editing = true }
                ForEach(state.momentsShown, id: \.userId) { m in
                    if let p = person(state, m.userId) {
                        bubble(p, Moments.title(m), mine: false) { open = MomentOpen(moment: m, person: p) }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
        }
        .sheet(isPresented: $editing) {
            MomentEditorSheet(model: model, current: model.state.myMomentShown) { editing = false }
        }
        .sheet(item: $open) { o in
            MomentReplySheet(model: model, moment: o.moment, person: o.person) { open = nil }
        }
    }

    private func person(_ state: UiState, _ id: Int) -> User? {
        state.friends.first { $0.id == id } ?? Demo.person(id) ?? Directory.get(id)
    }

    private func bubble(_ user: User, _ text: String, mine: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                // Облачко с мыслью — над аватаром, как записка
                Text(text)
                    .font(.custom(Fonts.interRegular, size: 12))
                    .foregroundStyle(mine ? Palette.lilac : Palette.ink)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .glass(radius: 14)
                Avatar(user: user, size: 52)
                Text(mine ? t("Вы") : user.firstName).textStyle(.label, Palette.mist).lineLimit(1)
            }
            .frame(maxWidth: 96)
        }
        .buttonStyle(.plain)
    }
}

/// Своё мгновение: до 60 знаков и эмодзи; «Убрать» — стереть раньше суток.
private struct MomentEditorSheet: View {
    let model: AppModel
    let current: Moment?
    let onClose: () -> Void
    @State private var text: String
    @State private var emoji: String
    @State private var error: String?

    private static let emojis = ["✨", "☕", "🎧", "📚", "🏃", "🌊", "🎨", "🍿", "😴", "🎉", "💭", "❤️"]

    init(model: AppModel, current: Moment?, onClose: @escaping () -> Void) {
        self.model = model
        self.current = current
        self.onClose = onClose
        _text = State(initialValue: current?.text ?? "")
        _emoji = State(initialValue: current?.emoji ?? "")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(t("Мгновение")).textStyle(.headline).accessibilityAddTraits(.isHeader)
            Text(t("Короткая мысль на сутки — её увидят друзья над чатами и смогут ответить."))
                .textStyle(.bodySmall, Palette.mist)
                .fixedSize(horizontal: false, vertical: true)
            GlassField(placeholder: t("Что у вас сейчас?"), text: $text, limit: Moments.maxText, singleLine: true)
            Text("\(text.count) / \(Moments.maxText)").textStyle(.label, Palette.mist)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Self.emojis, id: \.self) { e in
                        Button { emoji = emoji == e ? "" : e } label: {
                            Text(e).font(.title2).frame(width: 40, height: 40).glass(Circle(), strong: emoji == e)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            if let error { Text(error).textStyle(.bodySmall, Palette.error) }
            if current != nil {
                Button {
                    model.clearMoment()
                    onClose()
                } label: {
                    Text(t("Убрать мгновение")).textStyle(.labelLarge, Palette.pearlPink).padding(.vertical, 6)
                }
                .buttonStyle(.plain)
            }
            HStack(spacing: 10) {
                GhostButton(title: t("Отмена"), action: onClose)
                Spacer()
                GlowButton(title: t("Поделиться")) {
                    error = model.setMoment(text, emoji: emoji)
                    if error == nil { onClose() }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.night.ignoresSafeArea())
        .presentationDetents([.medium])
        .presentationBackground(Palette.night)
        .presentationCornerRadius(28)
    }
}

/// Мгновение друга: что и когда; ответ — в личку с цитатой.
private struct MomentReplySheet: View {
    let model: AppModel
    let moment: Moment
    let person: User
    let onClose: () -> Void
    @State private var reply = ""
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(person.name).textStyle(.headline).accessibilityAddTraits(.isHeader)
            Text(Moments.title(moment)).textStyle(.title)
            Text(agoTitle(max(0, Int(Date().timeIntervalSince(moment.createdAt) / 60)))).textStyle(.label, Palette.mist)
            GlassField(placeholder: t("Ответить в личку"), text: $reply, limit: 500, maxLines: 3)
            if let error { Text(error).textStyle(.bodySmall, Palette.error) }
            HStack(spacing: 10) {
                GhostButton(title: t("Закрыть"), action: onClose)
                Spacer()
                GlowButton(title: t("Отправить")) {
                    error = model.replyToMoment(moment, reply)
                    if error == nil { onClose() }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.night.ignoresSafeArea())
        .presentationDetents([.medium])
        .presentationBackground(Palette.night)
        .presentationCornerRadius(28)
    }
}
