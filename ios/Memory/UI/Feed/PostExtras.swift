import SwiftUI

/// Правка своей записи: текст и вложения (лишние можно убрать). Чек-ин и
/// опрос остаются как были. После сохранения у записи пометка «изменено».
/// То же — EditPostSheet в PostExtras.kt.
struct EditPostSheet: View {
    let model: AppModel
    let post: Post
    @State private var text: String
    @State private var media: [Attachment]
    @State private var error: String?

    init(model: AppModel, post: Post) {
        self.model = model
        self.post = post
        _text = State(initialValue: post.text)
        _media = State(initialValue: post.media)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text(t("Изменить запись").uppercased())
                    .textStyle(.label, Palette.mist)
                    .padding(.horizontal, 20)
                    .accessibilityAddTraits(.isHeader)
                GlassField(placeholder: t("Текст записи"), text: $text, limit: 2000, maxLines: 10)
                    .glass(radius: 18)
                    .padding(.horizontal, 16)
                MentionSuggestions(text: $text)
                    .padding(.horizontal, 16)
                // Фото и видео: порядок (первое — обложка), подписи, убрать; документы — как раньше
                let visual = media.filter { $0.kind != .document }
                if visual.count > 1 || visual.contains(where: { !$0.caption.isEmpty }) {
                    Text(t("Первое фото — обложка. Стрелками — порядок, под фото — подпись."))
                        .textStyle(.bodySmall, Palette.mist)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 20)
                }
                ForEach(Array(visual.enumerated()), id: \.element.id) { i, item in
                    EditMediaRow(
                        item: item, cover: i == 0, first: i == 0, last: i == visual.count - 1,
                        caption: Binding(
                            get: { media.first { $0.id == item.id }?.caption ?? "" },
                            set: { media = PostEdit.caption(media, id: item.id, text: $0) }
                        ),
                        onMove: { by in media = PostEdit.move(media, id: item.id, by: by) },
                        onCover: { media = PostEdit.cover(media, id: item.id) },
                        onRemove: { media.removeAll { $0.id == item.id } }
                    )
                }
                PendingAttachments(items: media.filter { $0.kind == .document }) { item in
                    media.removeAll { $0.id == item.id }
                }
                if post.checkIn != nil || post.poll != nil {
                    Text(t("Чек-ин и опрос остаются как были."))
                        .textStyle(.bodySmall, Palette.mist)
                        .padding(.horizontal, 20)
                }
                if let error {
                    Text(error)
                        .textStyle(.bodySmall, Palette.error)
                        .padding(.horizontal, 20)
                }
                HStack(spacing: 10) {
                    GhostButton(title: t("Отмена")) { model.cancelEdit() }
                    GlowButton(title: t("Сохранить")) { save() }
                }
                .padding(.horizontal, 16)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 20)
            .padding(.bottom, 12)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Palette.night.ignoresSafeArea())
        .onChange(of: text) { _, _ in error = nil }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Palette.night)
        .presentationCornerRadius(28)
    }

    private func save() {
        let removed = post.media.filter { a in !media.contains(where: { $0.id == a.id }) }
        error = model.saveEdit(post.id, text, media)
        // Убранные фото и видео больше не нужны — их копии удаляются с телефона
        if error == nil { removed.forEach(deleteAttachmentFiles) }
    }
}

/// Одно фото или видео в правке: миниатюра, «Обложка» у первого, стрелки
/// порядка, «Сделать обложкой», подпись и «убрать».
private struct EditMediaRow: View {
    let item: Attachment
    let cover: Bool
    let first: Bool
    let last: Bool
    @Binding var caption: String
    let onMove: (Int) -> Void
    let onCover: () -> Void
    let onRemove: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(spacing: 4) {
                MediaTile(attachment: item, maxPixel: 256)
                    .frame(width: 72, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                if cover { Text(t("Обложка")).textStyle(.label, Palette.lilac) }
            }
            VStack(alignment: .leading, spacing: 6) {
                GlassField(placeholder: t("Подпись к фото"), text: $caption, limit: PostEdit.maxCaption, maxLines: 3)
                    .glass(radius: 14)
                HStack(spacing: 6) {
                    chip(.back, t("Левее"), enabled: !first) { onMove(-1) }
                    chip(.forward, t("Правее"), enabled: !last) { onMove(1) }
                    if !cover {
                        Button(action: onCover) {
                            Text(t("Сделать обложкой")).textStyle(.labelLarge, Palette.lilac)
                                .padding(.horizontal, 8).padding(.vertical, 6)
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                    chip(.close, t("Убрать"), enabled: true, action: onRemove)
                }
            }
        }
        .padding(.horizontal, 16)
    }

    private func chip(_ icon: LineIcon, _ label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Glyph(kind: icon, color: enabled ? Palette.ink : Palette.mist.opacity(0.4), size: 18)
                .frame(width: 36, height: 36)
                .glass(Circle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(label)
    }
}

/// Запись, открытая по ссылке: отдельным экраном, с обсуждением и
/// «нравится». Назад — туда, где были.
struct PostScreen: View {
    let model: AppModel
    let post: Post

    var body: some View {
        let state = model.state
        let mine = post.author.id == state.me.id
        ScrollView {
            LazyVStack(spacing: 12) {
                HStack(spacing: 14) {
                    RoundGlyphButton(icon: .back) { model.closePost() }
                    Text(t("Запись").uppercased())
                        .textStyle(.headline)
                        .lineLimit(1)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 4)

                PostCard(
                    post: post,
                    onLike: { model.likeAny(post.id) },
                    friend: mine ? nil : state.friendState(post.author.id),
                    onFriend: { model.toggleFriend(post.author.id) },
                    onAuthor: {
                        model.closePost()
                        model.openPerson(post.author.id)
                    },
                    onComments: { model.openComments(post.id) },
                    onOpenMedia: model.openMedia,
                    onVote: { model.votePost(post.id, $0) },
                    onReport: mine ? nil : { model.reportPost(post) }
                )
            }
            .padding(.top, 12)
            .padding(.bottom, tabBarSpace)
        }
    }
}
