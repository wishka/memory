import SwiftUI

/// «📍 Кофейня у моря» под шапкой записи. Нажатие — карта (если у места есть точка).
/// То же — PlaceLine в RepostViews.kt.
struct PlaceLine: View {
    let place: SharedPlace
    let onOpen: () -> Void

    var body: some View {
        let row = HStack(spacing: 6) {
            Glyph(kind: .pin, color: Palette.lilac, size: 16)
            Text(place.title.isEmpty ? t("Место на карте") : place.title)
                .textStyle(.labelLarge, Palette.lilac)
                .lineLimit(1)
        }
        .padding(.vertical, 2)
        .contentShape(Capsule())
        if place.lat != 0 || place.lon != 0 {
            Button(action: onOpen) { row }
                .buttonStyle(.plain)
                .accessibilityHint(t("Показать на карте"))
        } else {
            row
        }
    }
}

/// «На фото: Вера, Марк» под снимками. Нажатие — список отмеченных.
/// То же — TaggedLine в RepostViews.kt.
struct TaggedLine: View {
    let userIds: [Int]
    let onOpen: () -> Void

    var body: some View {
        let names = userIds.compactMap { Demo.person($0)?.firstName }
        if !names.isEmpty {
            Button(action: onOpen) {
                HStack(spacing: 6) {
                    Glyph(kind: .personTag, color: Palette.mist, size: 16)
                    Text(names.count <= 2
                         ? tf("На фото: %s", names.joined(separator: ", "))
                         : tf("На фото: %s и ещё %s", names.prefix(2).joined(separator: ", "), names.count - 2))
                        .textStyle(.labelLarge, Palette.mist)
                        .lineLimit(1)
                }
                .padding(.vertical, 2)
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityHint(t("Кто отмечен"))
        }
    }
}

/// Кто отмечен на фото — нажатие открывает страницу человека; себя можно
/// убрать. То же — TaggedDialog в RepostViews.kt.
struct TaggedSheet: View {
    let userIds: [Int]
    let onPerson: (Int) -> Void
    var meId: Int? = nil
    var onUntagMe: () -> Void = {}
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(t("Отмечены на фото"))
                .textStyle(.headline)
                .accessibilityAddTraits(.isHeader)
            ScrollView {
                VStack(spacing: 4) {
                    ForEach(userIds.compactMap { Demo.person($0) }) { u in
                        Button { onPerson(u.id) } label: {
                            HStack(spacing: 10) {
                                Avatar(user: u, size: 36)
                                Text(u.name).textStyle(.body)
                                Spacer(minLength: 0)
                            }
                            .padding(6)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            HStack(spacing: 10) {
                if let meId, userIds.contains(meId) {
                    Button(action: onUntagMe) {
                        Text(t("Убрать отметку с собой")).textStyle(.labelLarge, Palette.pearlPink)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.plain)
                }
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

/// Репост: оригинал карточкой и свои слова над ним (по желанию).
/// Внизу — «В чат», если хочется не в ленту, а кому-то лично.
/// То же — RepostSheet в RepostViews.kt.
struct RepostSheet: View {
    let model: AppModel
    let post: Post
    @State private var text = ""
    @State private var error: String?

    var body: some View {
        let ref = model.postRef(post)
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text(t("Репост").uppercased())
                    .textStyle(.label, Palette.mist)
                    .padding(.horizontal, 20)
                    .accessibilityAddTraits(.isHeader)
                GlassField(placeholder: t("Добавьте пару слов — или оставьте пустым"), text: $text, limit: 2000, maxLines: 6)
                    .glass(radius: 18)
                    .padding(.horizontal, 16)
                MentionSuggestions(text: $text)
                    .padding(.horizontal, 16)
                PostRefCard(ref: ref, onOpen: {})
                    .padding(.horizontal, 16)
                    .allowsHitTesting(false)
                if let error {
                    Text(error)
                        .textStyle(.bodySmall, Palette.error)
                        .padding(.horizontal, 20)
                }
                HStack(spacing: 10) {
                    GhostButton(title: t("В чат")) { model.openSendToChat(post.id) }
                    GhostButton(title: t("В Личное")) { model.savePostToPersonal(post.id) }
                    Spacer()
                    GlowButton(title: t("Опубликовать")) { error = model.repost(post.id, text) }
                }
                .padding(.horizontal, 16)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 20)
            .padding(.bottom, 12)
        }
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: text) { _, _ in error = nil }
        .background(Palette.night.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationBackground(Palette.night)
        .presentationCornerRadius(28)
    }
}

/// Кому отправить запись целиком: «Личное» и переписки, со своими словами.
/// То же — SendToChatSheet в RepostViews.kt.
struct SendToChatSheet: View {
    let model: AppModel
    let post: Post

    var body: some View {
        let others = model.canShareToOthers(SharedFrom.post, post.author.id, closed: post.author.closed)
        SendTargetSheet(model: model, others: others) { chatId, text in
            model.sendPostToChat(post.id, chatId, text)
        }
    }
}

/// «Отправить» у истории: в «Личное»; свою — ещё и в переписку.
struct ShareStorySheet: View {
    let model: AppModel
    let story: Story

    var body: some View {
        let others = model.canShareToOthers(SharedFrom.story, story.authorId, closed: false)
        SendTargetSheet(model: model, others: others) { chatId, text in
            model.sendStoryToChat(story.id, chatId, text)
        }
    }
}

/// «Отправить» у PRISM: «Личное», переписки и «Поделиться через…».
struct SharePrismSheet: View {
    let model: AppModel
    let prism: Prism
    let onSystemShare: () -> Void

    var body: some View {
        let others = model.canShareToOthers(SharedFrom.prism, prism.author.id, closed: prism.author.closed)
        SendTargetSheet(model: model, others: others, onSystemShare: onSystemShare) { chatId, text in
            model.sendPrismToChat(prism.id, chatId, text)
        }
    }
}

/// Куда отправить целиком: первая строка — «Личное», ниже переписки (если
/// можно показывать другим: закрытый профиль и чужие истории — только себе).
private struct SendTargetSheet: View {
    let model: AppModel
    let others: Bool
    var onSystemShare: (() -> Void)? = nil
    let onSend: (Int, String) -> Void
    @State private var text = ""
    @State private var query = ""

    private var chats: [Chat] {
        if !others { return [] }
        let state = model.state
        let needle = query.trimmingCharacters(in: .whitespaces).lowercased()
        return state.chatList.filter { c in
            if c.personal || state.isBlocked(c.peer.id) { return false }
            return needle.isEmpty || c.shown.name.lowercased().contains(needle)
        }
    }

    var body: some View {
        let list = chats
        let searching = !query.trimmingCharacters(in: .whitespaces).isEmpty
        VStack(alignment: .leading, spacing: 10) {
            Text(t("Отправить").uppercased())
                .textStyle(.label, Palette.mist)
                .padding(.horizontal, 20)
                .accessibilityAddTraits(.isHeader)
            if others {
                GlassField(placeholder: t("Поиск по имени"), text: $query, limit: 40, singleLine: true)
                    .glass(Capsule())
                    .padding(.horizontal, 16)
            }
            GlassField(placeholder: t("Сообщение (необязательно)"), text: $text, limit: 1000, maxLines: 3)
                .glass(radius: 18)
                .padding(.horizontal, 16)
            ScrollView {
                LazyVStack(spacing: 0) {
                    if !searching {
                        ShareRow(title: t("Личное"), hint: t("Сохранить себе — видно на всех ваших телефонах"), icon: .bookmark) {
                            onSend(personalChatId, text)
                        }
                        if let share = onSystemShare {
                            ShareRow(title: t("Поделиться через…"), hint: "", icon: .share, action: share)
                        }
                    }
                    if !others {
                        Text(t("Это видят не все — отправить можно только себе"))
                            .textStyle(.bodySmall, Palette.mist)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 8)
                    } else if list.isEmpty && searching {
                        Text(t("Никого не нашли"))
                            .textStyle(.bodySmall, Palette.mist)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(20)
                    }
                    ForEach(list) { chat in
                        chatRow(chat)
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .padding(.top, 20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.night.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationBackground(Palette.night)
        .presentationCornerRadius(28)
    }

    private func chatRow(_ chat: Chat) -> some View {
        Button { onSend(chat.id, text) } label: {
            HStack(spacing: 12) {
                Avatar(user: chat.shown, size: 40)
                Text(chat.shown.name).textStyle(.title).lineLimit(1)
                Spacer(minLength: 0)
                Glyph(kind: .send, color: Palette.lilac, size: 20)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tf("Отправить: %s", chat.shown.name))
    }
}

/// Строка листа «Отправить»: значок в стеклянном круге, название и подсказка.
private struct ShareRow: View {
    let title: String
    let hint: String
    let icon: LineIcon
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Glyph(kind: icon, color: Palette.lilac, size: 20)
                    .frame(width: 40, height: 40)
                    .glass(Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).textStyle(.title).lineLimit(1)
                    if !hint.isEmpty {
                        Text(hint).textStyle(.bodySmall, Palette.mist).lineLimit(2)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}
