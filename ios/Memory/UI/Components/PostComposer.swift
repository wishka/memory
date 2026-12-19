import SwiftUI

/// Новая запись — в Ленте и в Историях: текст, фото и видео из галереи
/// или с камеры, свои стикеры, гифки, музыка, опрос и чек-ин («смотрю
/// фильм», «пробежал 5 км»). Треки, коллекции и недавние гифки — из модели.
/// Вложения видны плитками под полем, крестик убирает лишнее.
struct PostComposer: View {
    let model: AppModel
    var placeholder: String = t("Чем хочется поделиться?")
    var hintText: String = t("Видно в ленте")

    @State private var text = ""
    @State private var media: [Attachment] = []
    @State private var checkIn: CheckIn?
    @State private var choosingSticker = false
    @State private var choosingGif = false
    @State private var choosingMusic = false
    @State private var editingPoll = false
    @State private var poll: PollDraft?
    @State private var choosingCheckIn = false
    /// Сценарий быстрого чек-ина: сразу к заполнению; nil — выбор занятия.
    @State private var scenario: String?
    /// Где это было: подпись «📍 …» под шапкой записи и точка на карте.
    @State private var place: SharedPlace?
    @State private var choosingPlace = false
    /// Фото, на котором сейчас отмечают друзей.
    @State private var tagging: Attachment?
    /// Открытый черновик: опубликовали или сохранили — заменяется он, а не новый.
    @State private var draftId: Int64?
    @State private var draftsOpen = false
    @State private var scheduling = false
    /// «Продолжение следует»: запись станет частью этой серии (id 0 — новой).
    @State private var seriesPick: SeriesRef?
    @State private var choosingSeries = false

    private var canPublish: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !media.isEmpty || checkIn != nil || poll != nil
    }

    private var hint: String {
        if !media.isEmpty { return plural(media.count, "вложение", "вложения", "вложений") }
        return text.isEmpty ? hintText : "\(text.count) / 2000"
    }

    var body: some View {
        GlassCard {
            VStack(spacing: 0) {
                if let checkIn {
                    ZStack(alignment: .topTrailing) {
                        CheckInBadge(checkIn: checkIn)
                        Button { self.checkIn = nil } label: {
                            Glyph(kind: .close, color: Palette.ink, size: 14).frame(width: 26, height: 26).contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .padding(4)
                        .accessibilityLabel(t("Убрать чек-ин"))
                    }
                    .padding([.horizontal, .top], 12)
                    // «Вместе с»: друзья подтвердят — и чек-ин засчитается им тоже
                    CompanionsPicker(friends: model.state.friends, selected: Binding(
                        get: { self.checkIn?.with ?? [] },
                        set: { ids in self.checkIn?.with = ids }
                    ))
                    .padding([.horizontal, .top], 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                // Не «чистый лист»: сначала готовые сценарии — одно нажатие, и запись наполовину готова
                if checkIn == nil && text.isEmpty && media.isEmpty && poll == nil {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(quickScenarios.compactMap { activity($0) }) { a in
                                scenarioChip(a.emoji, t(Self.scenarioTitles[a.id] ?? a.title)) {
                                    scenario = a.id
                                    choosingCheckIn = true
                                }
                            }
                            scenarioChip("＋", t("Другое")) {
                                scenario = nil
                                choosingCheckIn = true
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.top, 12)
                    }
                }
                GlassField(placeholder: checkIn != nil ? t("Пара слов к чек-ину") : media.isEmpty ? t("…или просто напишите") : placeholder,
                           text: $text, limit: 2000)
                // «@ве…» — подсказки, кого упомянуть
                MentionSuggestions(text: $text)
                    .padding(.horizontal, 12)
                if let poll {
                    PendingPoll(draft: poll) { self.poll = nil }
                        .padding(.horizontal, 12)
                        .padding(.bottom, 10)
                }
                if let place {
                    HStack(spacing: 6) {
                        Glyph(kind: .globe, color: Palette.lilac, size: 16)
                        Text(place.title.isEmpty ? t("Место на карте") : place.title)
                            .textStyle(.labelLarge)
                            .lineLimit(1)
                        Button { self.place = nil } label: {
                            Glyph(kind: .close, color: Palette.mist, size: 14)
                                .frame(width: 32, height: 32)
                                .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(t("Убрать место"))
                    }
                    .padding(.leading, 12)
                    .glass(Capsule())
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 10)
                }
                PendingAttachments(items: media, onRemove: { item in
                    media.removeAll { $0.id == item.id }
                    deleteAttachmentFiles(item)
                }, onTag: { tagging = $0 })
                .padding(.bottom, media.isEmpty ? 0 : 10)
                if media.contains(where: { $0.kind == .photo && !$0.sticker && !$0.isGif }) && media.allSatisfy({ $0.tags.isEmpty }) {
                    Text(t("Нажмите на фото, чтобы отметить друзей"))
                        .textStyle(.label, Palette.mist)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 8)
                }
                HStack(spacing: 8) {
                    AttachButton(
                        documents: false, size: 40,
                        onMusic: { choosingMusic = true },
                        onSticker: { choosingSticker = true },
                        onGif: { choosingGif = true },
                        onPoll: { editingPoll = true }
                    ) { picked in
                        media = Array((media + picked).prefix(AppModel.maxMedia))
                    }
                    // Чек-ин — отдельной кнопкой: им пользуются часто
                    Button { choosingCheckIn = true } label: {
                        Glyph(kind: .pin, color: Palette.lilac, size: 20)
                            .frame(width: 40, height: 40)
                            .glass(Circle(), strong: checkIn != nil)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(t("Чек-ин"))
                    // Место — подпись «📍 …» под шапкой записи и точка на карте
                    Button { choosingPlace = true } label: {
                        Glyph(kind: .globe, color: Palette.lilac, size: 20)
                            .frame(width: 40, height: 40)
                            .glass(Circle(), strong: place != nil)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(t("Добавить место"))
                    // «⋯»: в черновики, опубликовать позже, открыть черновик
                    draftMenu
                    if let series = seriesPick {
                        // Часть серии — видно сразу; нажатие — без серии
                        Button { seriesPick = nil } label: {
                            Text("✦ «\(series.title)» · " + tf("часть %s", series.part)).textStyle(.bodySmall, Palette.lilac).lineLimit(1)
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint(t("Без серии"))
                    } else {
                        Text(hint).textStyle(.bodySmall, Palette.mist).lineLimit(1)
                    }
                    Spacer()
                    GlowButton(title: t("Поделиться"), enabled: canPublish) {
                        model.publish(text, media: media, checkIn: checkIn, poll: poll, place: place, series: seriesPick)
                        // Опубликовали черновик — из черновиков он уходит
                        if let draftId { model.deleteDraft(draftId) }
                        clear()
                    }
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 12)
            }
        }
        .cardPadding()
        .sheet(isPresented: $choosingSticker) { picker(gifs: false) }
        .sheet(isPresented: $choosingGif) { picker(gifs: true) }
        .sheet(isPresented: $choosingMusic) {
            MusicChooser(tracks: model.state.tracks, onPicked: { picked in
                media = Array((media + picked).prefix(AppModel.maxMedia))
            }, onClose: { choosingMusic = false })
        }
        .sheet(isPresented: $editingPoll) {
            PollEditorSheet { poll = $0 }
        }
        .sheet(isPresented: $choosingCheckIn, onDismiss: { scenario = nil }) {
            CheckInPicker(model: model, start: scenario) { checkIn = $0 }
        }
        .sheet(isPresented: $draftsOpen) {
            DraftsSheet(drafts: model.state.drafts, onOpen: { d in
                text = d.text
                media = d.media
                checkIn = d.checkIn
                poll = d.poll
                place = d.place
                draftId = d.id
                draftsOpen = false
            }, onDelete: { d in
                // Файлы черновика больше не нужны (если он не открыт сейчас в поле)
                if d.id != draftId { d.media.forEach(deleteAttachmentFiles) }
                model.deleteDraft(d.id)
            }, onClose: { draftsOpen = false })
        }
        .sheet(isPresented: $choosingSeries) {
            SeriesPickerSheet(mine: model.state.mySeries, onPick: { s in
                seriesPick = s
                choosingSeries = false
            }, onClose: { choosingSeries = false })
        }
        .sheet(isPresented: $scheduling) {
            ScheduleSheet(onPick: { at in
                model.publish(text, media: media, checkIn: nil, poll: poll, place: place, publishAt: at)
                if let draftId { model.deleteDraft(draftId) }
                clear()
                scheduling = false
            }, onClose: { scheduling = false })
        }
        .sheet(isPresented: $choosingPlace) {
            PlacePickerSheet(current: place, onDone: { place = $0; choosingPlace = false }, onDismiss: { choosingPlace = false })
        }
        // Отметить друзей на фото — снимок во весь экран
        .fullScreenCover(item: $tagging) { item in
            PhotoTagEditor(attachment: item, friends: model.state.friends, onDone: { tags in
                media = media.map { a in
                    guard a.id == item.id else { return a }
                    var x = a
                    x.tags = tags
                    return x
                }
                tagging = nil
            }, onDismiss: { tagging = nil })
        }
    }

    private func clear() {
        text = ""
        media = []
        checkIn = nil
        poll = nil
        place = nil
        draftId = nil
        seriesPick = nil
    }

    private var draftMenu: some View {
        let drafts = model.state.drafts
        return Menu {
            if canPublish {
                Button(t("В черновики")) {
                    model.saveDraft(PostDraft(id: draftId ?? model.newDraftId(), text: text, media: media,
                                              checkIn: checkIn, poll: poll, place: place))
                    clear()
                }
                // Чек-ин — про «сейчас»: его не откладывают; часть серии — тоже сразу
                if checkIn == nil && seriesPick == nil {
                    Button(t("Опубликовать позже…")) { scheduling = true }
                }
            }
            // «Продолжение следует»: часть своей серии или новая серия
            Button(seriesPick == nil ? t("Продолжение следует…") : t("Без серии")) {
                if seriesPick == nil { choosingSeries = true } else { seriesPick = nil }
            }
            Button(drafts.isEmpty ? t("Черновиков нет") : tf("Черновики · %s", drafts.count)) {
                if !drafts.isEmpty { draftsOpen = true }
            }
            .disabled(drafts.isEmpty)
        } label: {
            Glyph(kind: .more, color: Palette.lilac, size: 20)
                .frame(width: 40, height: 40)
                .glass(Circle(), strong: !drafts.isEmpty)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(t("Черновик или позже"))
    }

    /// Стикеры и гифки — один выбор; из «GIF» он открывается сразу на гифках.
    private func picker(gifs: Bool) -> some View {
        StickerPicker(
            stickers: model.state.stickers,
            onPick: { media = Array((media + [$0]).prefix(AppModel.maxMedia)) },
            onOpenStudio: { model.openProfileSection(.stickers) },
            packs: model.state.stickerPacks,
            recentGifs: model.state.recentGifs,
            gifs: true,
            startOnGifs: gifs
        )
    }

    /// Как сценарии звучат на кнопках: действие, а не занятие.
    private static let scenarioTitles: [String: String] = [
        "movie": "Посмотрел фильм",
        "run": "Пробежка",
        "book": "Книга",
        "place": "Я здесь",
    ]

    private func scenarioChip(_ emoji: String, _ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(emoji).font(.system(size: 18))
                Text(title).textStyle(.labelLarge)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .glass(Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// Место для записи: название и, по желанию, точка «где я сейчас».
/// Без точки место — просто подпись; с точкой — открывается на карте.
/// То же — PlacePickerDialog в PostComposer.kt.
struct PlacePickerSheet: View {
    let current: SharedPlace?
    let onDone: (SharedPlace?) -> Void
    let onDismiss: () -> Void
    @State private var title: String
    @State private var at: LatLon?
    @State private var busy = false
    @State private var failed = false

    init(current: SharedPlace?, onDone: @escaping (SharedPlace?) -> Void, onDismiss: @escaping () -> Void) {
        self.current = current
        self.onDone = onDone
        self.onDismiss = onDismiss
        _title = State(initialValue: current?.title ?? "")
        _at = State(initialValue: current.flatMap { $0.lat != 0 || $0.lon != 0 ? $0.at : nil })
    }

    var body: some View {
        let ready = !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || at != nil
        VStack(alignment: .leading, spacing: 12) {
            Text(t("Где это было?"))
                .textStyle(.headline)
                .accessibilityAddTraits(.isHeader)
            GlassField(placeholder: t("Название: кафе, парк, город"), text: $title, limit: 80, singleLine: true)
                .glass(Capsule())
            Button(action: locate) {
                HStack(spacing: 8) {
                    if busy {
                        ProgressView().tint(Palette.lilac)
                    } else {
                        Glyph(kind: .pin, color: Palette.lilac, size: 18)
                    }
                    Text(busy ? t("Ищем, где вы…") : at != nil ? t("Точка на карте добавлена") : t("Отметить, где я сейчас"))
                        .textStyle(.bodySmall)
                    Spacer(minLength: 0)
                }
                .padding(12)
                .glass(radius: 14, strong: at != nil)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(busy)
            if failed {
                Text(t("Не удалось определить, где вы. Включите геолокацию.")).textStyle(.bodySmall, Palette.error)
            }
            Spacer(minLength: 0)
            HStack(spacing: 10) {
                GhostButton(title: current != nil ? t("Убрать") : t("Отмена")) {
                    if current != nil { onDone(nil) } else { onDismiss() }
                }
                Spacer()
                GlowButton(title: t("Готово"), enabled: ready) {
                    onDone(SharedPlace(lat: at?.lat ?? 0, lon: at?.lon ?? 0,
                                       title: title.trimmingCharacters(in: .whitespacesAndNewlines)))
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.night.ignoresSafeArea())
        .presentationDetents([.medium])
        .presentationBackground(Palette.night)
        .presentationCornerRadius(28)
    }

    /// Где я сейчас — через Locator, как геолокация в переписке.
    private func locate() {
        guard !busy else { return }
        busy = true
        failed = false
        Task { @MainActor in
            let here = await Locator.shared.current()
            busy = false
            if let here { at = here } else { failed = true }
        }
    }
}

/// Черновики: нажатие — открыть в поле записи, корзина — удалить.
/// То же — DraftsDialog в PostComposer.kt.
struct DraftsSheet: View {
    let drafts: [PostDraft]
    let onOpen: (PostDraft) -> Void
    let onDelete: (PostDraft) -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(t("Черновики"))
                .textStyle(.headline)
                .accessibilityAddTraits(.isHeader)
            ScrollView {
                VStack(spacing: 6) {
                    ForEach(drafts) { d in
                        HStack(spacing: 8) {
                            Button { onOpen(d) } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(d.preview.isEmpty ? t("Пустой черновик") : d.preview)
                                        .textStyle(.body)
                                        .lineLimit(2)
                                    Text(agoTitle(max(0, Int(Date().timeIntervalSince(d.savedAt) / 60))))
                                        .textStyle(.bodySmall, Palette.mist)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            Button { onDelete(d) } label: {
                                Glyph(kind: .trash, color: Palette.mist, size: 18)
                                    .frame(width: 40, height: 40)
                                    .contentShape(Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(t("Удалить черновик"))
                        }
                        .padding(.vertical, 6)
                    }
                }
            }
            HStack {
                Spacer()
                GhostButton(title: t("Закрыть"), action: onClose)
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

/// «Опубликовать позже…»: дата и время выхода — от «через пару минут» до 60 дней.
struct ScheduleSheet: View {
    let onPick: (Date) -> Void
    let onClose: () -> Void
    @State private var at = Date().addingTimeInterval(60 * 60)
    @State private var error: String?

    var body: some View {
        let now = Date()
        VStack(alignment: .leading, spacing: 12) {
            Text(t("Опубликовать позже…"))
                .textStyle(.headline)
                .accessibilityAddTraits(.isHeader)
            DatePicker("", selection: $at, in: now.addingTimeInterval(120)...now.addingTimeInterval(maxScheduleSeconds))
                .datePickerStyle(.graphical)
                .environment(\.locale, L10n.shared.locale)
                .tint(Palette.lilac)
            if let error {
                Text(error).textStyle(.bodySmall, Palette.error)
            }
            HStack(spacing: 10) {
                GhostButton(title: t("Отмена"), action: onClose)
                Spacer()
                GlowButton(title: t("Готово")) {
                    let current = Date()
                    if at <= current.addingTimeInterval(60) {
                        error = t("Выберите время позже, чем сейчас")
                    } else if at > current.addingTimeInterval(maxScheduleSeconds) {
                        error = t("Отложить можно не больше чем на 60 дней")
                    } else {
                        onPick(at)
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.night.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationBackground(Palette.night)
        .presentationCornerRadius(28)
    }
}
