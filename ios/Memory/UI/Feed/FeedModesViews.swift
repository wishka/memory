import SwiftUI

// Выбор ленты, свои ленты и «Почему я это вижу». То же — FeedModesViews.kt.

/// Близость из «Созвездия» — для «Для вас» и «Почему я это вижу».
private func closeness(_ state: UiState) -> [Int: Double] {
    FeedRank.closeness(Constellation.build(meId: state.me.id, friends: state.friends, posts: state.posts, chats: state.chats,
                                           witnessed: state.witnessed, capsules: state.capsules))
}

/// Записи выбранной ленты («Для вас» или своей) — уже по порядку.
func rankedFeed(_ state: UiState, _ choice: FeedChoice) -> [Post] {
    let explore = state.exploreVisible
    switch choice {
    case .friends:
        return state.feedWithOlder
    case .forYou:
        return FeedRank.forYou(state.feedWithOlder, explore: explore, following: state.following, closeness: closeness(state), now: Date())
    case .custom(let id):
        guard let f = state.customFeeds.first(where: { $0.id == id }) else { return [] }
        return FeedRank.custom(state.feedWithOlder, explore: explore, f)
    }
}

/// «Друзья · Для вас · свои ленты · ＋»: какую ленту смотреть.
struct FeedChoiceRow: View {
    let model: AppModel

    var body: some View {
        let state = model.state
        let current = FeedChoice.of(state.feedChoice)
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Chip(text: t("Друзья"), active: current == .friends) { model.chooseFeed(.friends) }
                Chip(text: t("Для вас"), active: current == .forYou) { model.chooseFeed(.forYou) }
                ForEach(state.customFeeds) { f in
                    let on = current == .custom(f.id)
                    // Нажатие на открытую свою ленту — править правила
                    Chip(text: f.name, active: on) { on ? model.openFeedEditor(f.id) : model.chooseFeed(.custom(f.id)) }
                }
                if state.customFeeds.count < FeedRank.maxFeeds {
                    Chip(text: "＋ " + t("Своя лента")) { model.openFeedEditor() }
                }
            }
            .padding(.horizontal, 16)
        }
    }
}

/// Своя лента пуста или «Для вас» пока не из чего собрать.
struct FeedEmptyCard: View {
    let model: AppModel
    let choice: FeedChoice

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 8) {
                if case .custom(let id) = choice {
                    Text(t("Пока ничего не подходит под правила этой ленты")).textStyle(.body)
                    GhostButton(title: t("Изменить правила")) { model.openFeedEditor(id) }
                } else {
                    Text(t("Пока здесь пусто — подпишитесь на людей или загляните позже")).textStyle(.body)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 16)
    }
}

/// «Почему я это вижу»: причины, по которым запись в этой ленте.
struct WhySheet: View {
    let model: AppModel
    let post: Post

    var body: some View {
        let state = model.state
        let choice = FeedChoice.of(state.feedChoice)
        var custom: CustomFeed? = nil
        if case .custom(let id) = choice { custom = state.customFeeds.first { $0.id == id } }
        let reasons = FeedRank.why(post, choice: choice, meId: state.me.id, following: state.following,
                                   closeness: closeness(state), custom: custom, feedMark: state.feedMark, now: Date())
        return VStack(alignment: .leading, spacing: 10) {
            Text(t("Почему я это вижу")).textStyle(.headline).accessibilityAddTraits(.isHeader)
            ForEach(reasons, id: \.self) { r in
                Text("✦ \(r)").textStyle(.body).fixedSize(horizontal: false, vertical: true)
            }
            Text(t("Ленту собирает телефон: по вашим подпискам, общим моментам и правилам своих лент. Рекламы и скрытых правил нет."))
                .textStyle(.bodySmall, Palette.mist)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                GlowButton(title: t("Понятно")) { model.closeWhy() }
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

/// Своя лента: название и правила — люди, типы записей, теги.
struct FeedEditorSheet: View {
    let model: AppModel
    let existing: CustomFeed?
    @State private var name: String
    @State private var people: Set<Int>
    @State private var kinds: Set<PostFilter>
    @State private var tags: String
    @State private var error: String?

    init(model: AppModel, existing: CustomFeed?) {
        self.model = model
        self.existing = existing
        _name = State(initialValue: existing?.name ?? "")
        _people = State(initialValue: existing?.people ?? [])
        _kinds = State(initialValue: existing?.kinds ?? [])
        _tags = State(initialValue: (existing?.tags.sorted() ?? []).map { "#\($0)" }.joined(separator: ", "))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text(existing == nil ? t("Своя лента") : t("Правила ленты")).textStyle(.headline).accessibilityAddTraits(.isHeader)
                GlassField(placeholder: t("Название: «Горы»"), text: $name, limit: FeedRank.maxName, singleLine: true)
                Text(t("ЛЮДИ (пусто — все)")).textStyle(.label, Palette.mist)
                FlowLayout(spacing: 6) {
                    ForEach(model.state.friends) { f in
                        Chip(text: f.firstName, active: people.contains(f.id)) {
                            if people.contains(f.id) { people.remove(f.id) } else { people.insert(f.id) }
                            error = nil
                        }
                    }
                }
                Text(t("ЗАПИСИ (пусто — любые)")).textStyle(.label, Palette.mist)
                FlowLayout(spacing: 6) {
                    ForEach(PostFilter.allCases, id: \.self) { k in
                        Chip(text: t(k.title), active: kinds.contains(k)) {
                            if kinds.contains(k) { kinds.remove(k) } else { kinds.insert(k) }
                            error = nil
                        }
                    }
                }
                Text(t("ТЕГИ (пусто — любые)")).textStyle(.label, Palette.mist)
                GlassField(placeholder: t("#горы, #море"), text: $tags, limit: 200, singleLine: true)
                if let error { Text(error).textStyle(.bodySmall, Palette.error) }
                if let existing {
                    Button { model.deleteCustomFeed(existing.id) } label: {
                        Text(t("Удалить ленту")).textStyle(.labelLarge, Palette.pearlPink).padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                }
                HStack(spacing: 10) {
                    GhostButton(title: t("Отмена")) { model.closeFeedEditor() }
                    Spacer()
                    GlowButton(title: t("Сохранить")) {
                        error = model.saveCustomFeed(CustomFeed(id: existing?.id ?? 0, name: name, people: people, kinds: kinds, tags: FeedRank.parseTags(tags)))
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Palette.night.ignoresSafeArea())
        .onChange(of: name) { _, _ in error = nil }
        .presentationDetents([.large])
        .presentationBackground(Palette.night)
        .presentationCornerRadius(28)
    }
}
