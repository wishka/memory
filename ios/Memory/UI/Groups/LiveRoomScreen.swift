import SwiftUI

/// Живой чат группы — во весь экран: общий разговор участников в реальном
/// времени. Нажатие на сообщение — ответить или удалить. То же — LiveRoomScreen.kt.
struct LiveRoomScreen: View {
    let model: AppModel
    let group: MemoryGroup
    let room: LiveRoom
    @State private var text = ""
    @State private var replyTo: RoomMessage?
    @State private var error: String?

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                RoundGlyphButton(icon: .back) { model.closeRoom() }
                VStack(alignment: .leading, spacing: 2) {
                    Text(group.name).textStyle(.title).lineLimit(1)
                    Text(status).textStyle(.label, Palette.mist)
                }
                Spacer()
            }
            .padding(12)

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 6) {
                        if room.messages.isEmpty && !room.loading {
                            Text(t("Здесь пока тихо. Напишите первым — увидят все участники, кто сейчас в чате."))
                                .textStyle(.bodySmall, Palette.mist)
                                .padding(24)
                        }
                        ForEach(room.messages) { m in
                            bubble(m).id(m.id)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                }
                .onChange(of: room.messages.count) { _, _ in
                    if let last = room.messages.last { withAnimation { proxy.scrollTo(last.id, anchor: .bottom) } }
                }
                .onAppear {
                    if let last = room.messages.last { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }

            if let r = replyTo {
                Button { replyTo = nil } label: {
                    Text("↩ " + String(r.text.prefix(80)) + "  ✕").textStyle(.labelLarge, Palette.lilac).lineLimit(1)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
                .accessibilityHint(t("Без ответа"))
            }
            if let error { Text(error).textStyle(.bodySmall, Palette.error).padding(.horizontal, 16) }
            HStack(spacing: 8) {
                GlassField(placeholder: t("Сообщение в чат группы"), text: $text, limit: LiveChat.maxText, maxLines: 4)
                    .glass(radius: 22)
                Button {
                    error = model.sayInRoom(text, replyTo: max(0, replyTo?.id ?? 0))
                    if error == nil {
                        text = ""
                        replyTo = nil
                    }
                } label: {
                    Glyph(kind: .send, color: Palette.lilac, size: 20)
                        .frame(width: 44, height: 44)
                        .glass(Circle(), strong: !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .buttonStyle(.plain)
                .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .accessibilityLabel(t("Отправить"))
            }
            .padding(12)
        }
        .background(Palette.void.ignoresSafeArea())
    }

    private var status: String {
        if room.loading { return t("Подключаемся…") }
        if let e = room.error { return e }
        return room.online > 0 ? tf("Живой чат · на связи: %s", room.online) : t("Живой чат")
    }

    private func author(_ id: Int) -> User? {
        if id == model.state.me.id { return model.state.me }
        return model.state.friends.first { $0.id == id } ?? Demo.person(id) ?? Directory.get(id)
    }

    @ViewBuilder
    private func bubble(_ m: RoomMessage) -> some View {
        let mine = m.authorId == model.state.me.id
        let who = author(m.authorId)
        let quoted = m.replyTo > 0 ? room.messages.first { $0.id == m.replyTo } : nil
        HStack(alignment: .bottom, spacing: 6) {
            if mine { Spacer(minLength: 40) }
            if !mine, let who { Avatar(user: who, size: 28) }
            VStack(alignment: .leading, spacing: 2) {
                if !mine { Text(who?.name ?? t("Участник")).textStyle(.label, Palette.lilac) }
                if let q = quoted { Text("↩ " + String(q.text.prefix(60))).textStyle(.label, Palette.mist).lineLimit(1) }
                Text(m.text).textStyle(.body).fixedSize(horizontal: false, vertical: true)
                Text(m.pending ? "…" : Self.time(m.sentAt)).textStyle(.label, Palette.mist)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: 280, alignment: .leading)
            .glass(radius: 18, strong: mine)
            .contextMenu {
                if !m.pending {
                    Button(t("Ответить")) { replyTo = m }
                }
                if mine || group.mine {
                    Button(t("Удалить"), role: .destructive) { model.deleteRoomMessage(m.id) }
                }
            }
            if !mine { Spacer(minLength: 40) }
        }
    }

    private static func time(_ ms: Int64) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: Date(timeIntervalSince1970: Double(ms) / 1000))
    }
}
