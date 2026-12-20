import SwiftUI

/// Под записью: «Читатели добавили контекст» — нажать, чтобы оценить или прочитать все.
struct NoteCard: View {
    let note: ReaderNote
    let onOpen: () -> Void
    @Environment(\.linkActions) private var links

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("📝 " + t("Читатели добавили контекст")).textStyle(.labelLarge, Palette.lilac)
            Text(note.text).textStyle(.bodySmall, Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            if !note.source.isEmpty {
                Button { links?.onUrl(note.source) } label: {
                    Text("↗ " + ReaderNotes.host(note.source)).textStyle(.label, Palette.lilac)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.lilac.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.lilac.opacity(0.5), lineWidth: 1))
        .contentShape(Rectangle())
        .onTapGesture(perform: onOpen)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(t("Заметки читателей"))
    }
}

/// Все заметки к записи: оценить, написать свою, удалить свою.
struct NotesSheetView: View {
    let model: AppModel
    let sheet: NotesSheet
    @State private var writing = false
    @State private var text = ""
    @State private var source = ""
    @State private var error: String?
    @State private var sending = false

    var body: some View {
        let state = model.state
        let minePost = state.findPost(sheet.postId)?.author.id == state.me.id
        VStack(alignment: .leading, spacing: 12) {
            Text(t("Заметки читателей")).textStyle(.headline).accessibilityAddTraits(.isHeader)
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text(minePost
                         ? t("Читатели могут добавить к вашей записи контекст. Его покажут, когда достаточно людей отметят его полезным; кто написал — не видно.")
                         : t("Добавьте контекст, если в записи чего-то не хватает или есть ошибка. Заметку покажут, когда её отметят полезной хотя бы трое; ваше имя не видно."))
                        .textStyle(.bodySmall, Palette.mist)
                        .fixedSize(horizontal: false, vertical: true)
                    if sheet.loading {
                        Text(t("Загружаем…")).textStyle(.bodySmall, Palette.mist)
                    } else if let e = sheet.error {
                        Text(e).textStyle(.bodySmall, Palette.pearlPink)
                    } else if sheet.items.isEmpty && !writing {
                        Text(t("Заметок пока нет.")).textStyle(.bodySmall, Palette.mist)
                    }
                    ForEach(sheet.items) { n in
                        NoteRowView(note: n, onRate: { model.rateNote(n.id, helpful: $0) }, onDelete: { model.deleteNote(n.id) })
                    }
                    if sheet.canWrite && !sheet.loading && writing {
                        GlassField(placeholder: t("Что важно знать о записи? Факты, без оценок"), text: $text, limit: ReaderNotes.max, maxLines: 8)
                        Text(tf("%s / %s", text.count, ReaderNotes.max)).textStyle(.label, Palette.mist)
                        GlassField(placeholder: t("Источник: https://…"), text: $source, limit: 500, singleLine: true, keyboard: .URL, plain: true)
                        if let error { Text(error).textStyle(.bodySmall, Palette.pearlPink) }
                    }
                }
            }
            HStack(spacing: 10) {
                if writing {
                    GhostButton(title: t("Отмена")) { writing = false; error = nil }
                    Spacer()
                    GlowButton(title: t("Отправить")) {
                        guard !sending else { return }
                        sending = true
                        model.writeNote(text, source: source) { problem in
                            sending = false
                            error = problem
                            if problem == nil { writing = false; text = ""; source = "" }
                        }
                    }
                } else {
                    GhostButton(title: t("Готово")) { model.closeNotes() }
                    Spacer()
                    if sheet.canWrite && !sheet.loading {
                        GlowButton(title: "＋ " + t("Написать заметку")) { writing = true }
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.night.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationBackground(Palette.night)
        .presentationCornerRadius(28)
    }
}

private struct NoteRowView: View {
    let note: NoteItem
    let onRate: (Bool) -> Void
    let onDelete: () -> Void
    @Environment(\.linkActions) private var links

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(note.shown ? "✓ " + t("Показывается под записью") : (note.mine ? t("Ваша заметка · ждёт оценок") : t("Ждёт оценок")))
                .textStyle(.label, note.shown ? Palette.lilac : Palette.mist)
            Text(note.text).textStyle(.bodySmall, Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            if !note.source.isEmpty {
                Button { links?.onUrl(note.source) } label: {
                    Text("↗ " + ReaderNotes.host(note.source)).textStyle(.label, Palette.lilac)
                }
                .buttonStyle(.plain)
            }
            HStack(spacing: 8) {
                if note.canRate {
                    rateChip("👍 " + t("Полезно"), note.helpful, on: note.rating == true) { onRate(true) }
                    rateChip("👎 " + t("Бесполезно"), note.unhelpful, on: note.rating == false) { onRate(false) }
                } else {
                    Text(tf("👍 %s · 👎 %s", note.helpful, note.unhelpful)).textStyle(.label, Palette.mist)
                }
                Spacer()
                if note.mine {
                    Button(t("Удалить"), action: onDelete)
                        .font(TextStyle.label.font)
                        .foregroundStyle(Palette.pearlPink)
                        .buttonStyle(.plain)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background((note.shown ? Palette.lilac.opacity(0.10) : Palette.mist.opacity(0.06)), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func rateChip(_ title: String, _ count: Int, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text("\(title) \(count)")
                .textStyle(.label, on ? Palette.night : Palette.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(on ? Palette.lilac : Palette.mist.opacity(0.12), in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
