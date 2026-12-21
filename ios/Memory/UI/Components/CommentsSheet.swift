import PhotosUI
import SwiftUI
import UIKit

/// Обсуждение записи или PRISM — шторка снизу: комментарии и поле ввода.
/// total — сколько всего комментариев (у демо-записей видна только часть).
/// Долгое нажатие на комментарий — меню: ответить, скопировать, страница
/// автора, пожаловаться (на чужой — окно жалобы) или удалить (свой). «Нравится» — только
/// сердечком. Ответить можно и своим стикером из «Студии».
struct CommentsSheet: View {
    let total: Int
    let comments: [Comment]
    let myId: Int
    let onSend: (String, String?, Attachment?) -> Void
    let onDelete: (Int64) -> Void
    let onReport: (Int64) -> Void
    let onLike: (Int64) -> Void
    let onAuthor: (Int) -> Void
    /// Свои стикеры из «Студии» — ответить стикером.
    var stickers: [Sticker] = []
    /// Скрыто ли фильтром (комментарии к своему); nil — показывать.
    var hiddenOf: (Comment) -> HiddenReason? = { _ in nil }
    /// Автор выключил комментарии — поле ввода прячется.
    var closed: Bool = false
    /// Своя запись: переключатель «Выключить комментарии».
    var onToggleClosed: (() -> Void)? = nil
    /// Комментарий с фото, видео или гифками; nil — только текст и стикеры (PRISM).
    var onSendMedia: ((String, String?, [Attachment]) -> Void)? = nil
    /// Открыть фото или видео комментария на весь экран.
    var onOpenMedia: (Attachment) -> Void = { _ in }
    /// Недавние гифки — во вкладке «GIF».
    var recentGifs: [Attachment] = []

    /// Сколько фото, видео и гифок — в одном комментарии (как на сервере).
    private static let maxFiles = 4

    @State private var choosingSticker = false
    @State private var choosingGif = false
    @State private var mediaMenu = false
    @State private var showGallery = false
    @State private var galleryItems: [PhotosPickerItem] = []
    @State private var loadingMedia = false
    /// Выбранные, но ещё не отправленные фото, видео и гифки.
    @State private var attached: [Attachment] = []
    /// Свёрнутые фильтром, которые открыли «Показать».
    @State private var revealed: Set<Int64> = []
    @State private var text = ""
    /// Кому отвечаем: имя автора комментария; nil — просто комментарий.
    @State private var replyTo: String?
    @State private var menu: Comment?
    @State private var notice: String?
    @FocusState private var focused: Bool

    private var canSend: Bool { !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !attached.isEmpty }

    var body: some View {
        VStack(spacing: 0) {
            Text(plural(total, "комментарий", "комментария", "комментариев").uppercased())
                .textStyle(.label, Palette.mist)
                .padding(.top, 18)
                .padding(.bottom, 6)

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 14) {
                        if comments.isEmpty {
                            Text(t("Пока никто не написал. Будьте первым."))
                                .textStyle(.bodySmall, Palette.mist)
                                .padding(.vertical, 20)
                        }
                        ForEach(comments) { c in
                            commentItem(c).id(c.id)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                }
                .onChange(of: comments.count) { _, _ in
                    if let last = comments.last {
                        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            }

            if let notice {
                Text(notice)
                    .textStyle(.labelLarge, Palette.lilac)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .glass(Capsule())
                    .padding(.bottom, 6)
                    .transition(.opacity)
            }
            FadeLine()
            if let onToggleClosed {
                Button(action: onToggleClosed) {
                    Text(closed ? t("Включить комментарии") : t("Выключить комментарии"))
                        .textStyle(.labelLarge, Palette.lilac)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 8)
                .padding(.top, 4)
            }
            if closed && onToggleClosed == nil {
                Text(t("Автор выключил комментарии"))
                    .textStyle(.bodySmall, Palette.mist)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
            } else {
                inputArea
            }
        }
        .background(Palette.night.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Palette.night)
        .sheet(isPresented: $choosingSticker) {
            StickerPicker(stickers: stickers) { sticker in
                onSend(text, replyTo, sticker)
                text = ""
                replyTo = nil
            }
        }
        .sheet(isPresented: $choosingGif) {
            // Гифка не уходит сразу: ложится к фото, можно дописать текст
            StickerPicker(stickers: stickers, onPick: { gif in
                if attached.count < Self.maxFiles { attached.append(gif) } else { MediaFiles.delete(gif) }
            }, recentGifs: recentGifs, gifs: true, startOnGifs: true)
        }
        .photosPicker(
            isPresented: $showGallery, selection: $galleryItems,
            maxSelectionCount: max(1, Self.maxFiles - attached.count), matching: .any(of: [.images, .videos])
        )
        .onChange(of: galleryItems) { _, items in
            guard !items.isEmpty else { return }
            galleryItems = []
            loadGallery(items)
        }
        .glassActions($mediaMenu, actions: [
            GlassAction(icon: .image, title: t("Фото или видео")) { showGallery = true },
            GlassAction(icon: .gif, title: "GIF") { choosingGif = true },
        ])
        // Закрыли, не отправив, — свои копии файлов больше не нужны
        .onDisappear { attached.forEach { MediaFiles.delete($0) } }
        .glassActions(item: $menu, title: { $0.author.name }, message: { String($0.text.prefix(80)) }) { c in
            actions(c)
        }
    }

    /// Ответ кому, подсказки упоминаний и поле ввода.
    @ViewBuilder
    private var inputArea: some View {
        if let replyTo {
            HStack(spacing: 8) {
                Glyph(kind: .reply, color: Palette.lilac, size: 16)
                Text(tf("Ответ для %s", replyTo)).textStyle(.labelLarge, Palette.lilac)
                Spacer()
                Button { self.replyTo = nil } label: {
                    Glyph(kind: .close, color: Palette.mist, size: 16).frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(LineIcon.close.label)
            }
            .padding(.leading, 20)
            .padding(.trailing, 8)
            .padding(.top, 6)
        }
        // «@ве…» — подсказки, кого упомянуть
        MentionSuggestions(text: $text)
            .padding(.horizontal, 12)
        // Что уйдёт с комментарием: миниатюры с крестиком
        if !attached.isEmpty || loadingMedia {
            HStack(spacing: 8) {
                PendingAttachments(items: attached) { a in
                    attached.removeAll { $0.id == a.id }
                    MediaFiles.delete(a)
                }
                if loadingMedia { ProgressView().tint(Palette.lilac).padding(.trailing, 12) }
            }
            .padding(.top, 8)
        }
        HStack(alignment: .bottom, spacing: 10) {
            Button { choosingSticker = true } label: {
                Glyph(kind: .sticker, color: Palette.lilac, size: 22)
                    .frame(width: 46, height: 46)
                    .glass(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(t("Стикер"))
            if onSendMedia != nil {
                let room = attached.count < Self.maxFiles
                Button { mediaMenu = true } label: {
                    Glyph(kind: .image, color: room ? Palette.lilac : Palette.mist, size: 22)
                        .frame(width: 46, height: 46)
                        .glass(Circle())
                }
                .buttonStyle(.plain)
                .disabled(!room || loadingMedia)
                .accessibilityLabel(t("Фото, видео или GIF"))
            }
            GlassField(placeholder: t("Комментарий"), text: $text, limit: 1000, maxLines: 4)
                .glass(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .focused($focused)
            Button {
                if !attached.isEmpty, let onSendMedia {
                    let files = attached
                    // Файлы теперь у комментария — шторка их не удаляет
                    attached = []
                    onSendMedia(text, replyTo, files)
                } else {
                    onSend(text, replyTo, nil)
                }
                text = ""
                replyTo = nil
            } label: {
                Glyph(kind: .send, color: canSend ? Palette.onAccent : Palette.mist)
                    .frame(width: 46, height: 46)
                    .background(
                        Circle().fill(
                            canSend
                                ? LinearGradient(colors: [Palette.accentA, Palette.accentB], startPoint: .topLeading, endPoint: .bottomTrailing)
                                : LinearGradient(colors: [Palette.plum, Palette.plum], startPoint: .top, endPoint: .bottom)
                        )
                    )
            }
            .buttonStyle(.plain)
            .disabled(!canSend)
            .accessibilityLabel(LineIcon.send.label)
        }
        .padding(12)
    }

    /// Комментарий или, если скрыт фильтром, «Скрыто: … · Показать».
    @ViewBuilder
    private func commentItem(_ c: Comment) -> some View {
        if let reason = hiddenOf(c), !revealed.contains(c.id) {
            Button { revealed.insert(c.id) } label: {
                Text(hiddenShowTitle(reason))
                    .textStyle(.bodySmall, Palette.mist)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(8)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(t("Показать"))
        } else {
            row(c)
        }
    }

    private func actions(_ c: Comment) -> [GlassAction] {
        var list = [
            GlassAction(icon: .reply, title: t("Ответить")) {
                replyTo = c.author.name
                focused = true
            },
            GlassAction(icon: .copy, title: t("Скопировать")) {
                UIPasteboard.general.string = c.text
                show(t("Скопировано"))
            },
            GlassAction(icon: .profile, title: t("Страница автора")) { onAuthor(c.author.id) },
        ]
        if c.author.id == myId {
            list.append(GlassAction(icon: .trash, title: t("Удалить"), destructive: true) { onDelete(c.id) })
        } else {
            // Откроется окно жалобы: причина и «заблокировать автора»
            list.append(GlassAction(icon: .flag, title: t("Пожаловаться"), destructive: true) { onReport(c.id) })
        }
        return list
    }

    /// Фото и видео из галереи — копии в папку вложений.
    private func loadGallery(_ items: [PhotosPickerItem]) {
        loadingMedia = true
        Task { @MainActor in
            var picked: [Attachment] = []
            for item in items.prefix(max(0, Self.maxFiles - attached.count)) {
                let isVideo = item.supportedContentTypes.contains { $0.conforms(to: .movie) }
                if isVideo {
                    if let movie = try? await item.loadTransferable(type: PickedMovie.self) {
                        if let a = MediaFiles.importFile(at: movie.url, kind: .video) { picked.append(a) }
                        try? FileManager.default.removeItem(at: movie.url)
                    }
                } else if let data = try? await item.loadTransferable(type: Data.self) {
                    let ext = item.supportedContentTypes.first?.preferredFilenameExtension ?? "jpg"
                    if let a = MediaFiles.save(data, kind: .photo, ext: ext) { picked.append(a) }
                }
            }
            loadingMedia = false
            if picked.count < items.count { show(tf("В комментарий — до %s фото или видео", String(Self.maxFiles))) }
            let room = max(0, Self.maxFiles - attached.count)
            attached.append(contentsOf: picked.prefix(room))
            picked.dropFirst(room).forEach { MediaFiles.delete($0) }
        }
    }

    private func show(_ text: String) {
        withAnimation { notice = text }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            withAnimation { if notice == text { notice = nil } }
        }
    }

    private func row(_ c: Comment) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Button { onAuthor(c.author.id) } label: {
                Avatar(user: c.author, size: 34)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(c.author.name)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text(c.author.name).textStyle(.title).lineLimit(1)
                    Text(agoTitle(minutesSince(c.createdAt, c.minutesAgo))).textStyle(.bodySmall, Palette.mist)
                }
                if let to = c.replyTo, !to.isEmpty {
                    Text(tf("ответ для %s", to)).textStyle(.label, Palette.lilac)
                }
                if !c.text.isEmpty {
                    RichText(text: c.text).fixedSize(horizontal: false, vertical: true)
                }
                if let sticker = c.sticker {
                    StickerView(attachment: sticker, size: 110)
                }
                if !c.media.isEmpty {
                    CommentMediaGrid(media: c.media, onOpen: onOpenMedia).padding(.top, 4)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onLongPressGesture(minimumDuration: 0.4) {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                menu = c
            }
            .accessibilityAction(named: t("Действия")) { menu = c }
            // «Нравится» комментарию: сердце и число под ним
            Button { onLike(c.id) } label: {
                VStack(spacing: 0) {
                    LikeHeart(liked: c.liked, color: c.liked ? Palette.lilac : Palette.mist, size: 18)
                    if c.likes > 0 {
                        Text("\(c.likes)").textStyle(.label, c.liked ? Palette.lilac : Palette.mist)
                    }
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.selection, trigger: c.liked)
            .accessibilityLabel(tf("Нравится: %s", c.likes))
            .accessibilityAddTraits(c.liked ? .isSelected : [])
        }
    }
}

/// Фото, видео и гифки комментария: одно — побольше, целиком, без обрезки;
/// несколько — квадратики в ряд. Нажатие — на весь экран.
private struct CommentMediaGrid: View {
    let media: [Attachment]
    let onOpen: (Attachment) -> Void

    var body: some View {
        if media.count == 1, let a = media.first {
            MediaTile(attachment: a, maxPixel: 480, fit: true) { onOpen(a) }
                .frame(width: 220, height: 220)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        } else {
            HStack(spacing: 6) {
                ForEach(media) { a in
                    MediaTile(attachment: a, maxPixel: 320) { onOpen(a) }
                        .aspectRatio(1, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                // Меньше четырёх — квадратики того же размера
                ForEach(0..<max(0, 4 - media.count), id: \.self) { _ in
                    Color.clear.aspectRatio(1, contentMode: .fit)
                }
            }
        }
    }
}
