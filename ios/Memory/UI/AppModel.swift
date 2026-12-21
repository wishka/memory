import Foundation
import Observation

/// Вкладки нижней панели — в порядке слева направо.
enum AppTab: String, CaseIterable, Identifiable {
    case feed = "Лента"
    case stories = "Истории"
    case prism = "PRISM"
    case chats = "Чаты"
    case groups = "Группы"
    case together = "Вместе"
    case profile = "Профиль"

    var id: String { rawValue }
    /// Название на выбранном языке.
    var title: String { t(rawValue) }
}

/// Разделы профиля за счётчиками: записи, друзья, группы, сохранённое, заявки в друзья.
enum ProfileSection: String, CaseIterable {
    case posts = "Записи"
    /// Друзья (взаимно): у себя — с «Написать» и удалением из друзей, у другого — его друзья.
    case friends = "Друзья"
    case groups = "Группы"
    case saved = "Сохранённое"
    case music = "Моя музыка"
    case stickers = "Студия"
    case recap = "Итоги"
    case shelf = "Полка"
    /// Входящие заявки в друзья и отправленные мной.
    case requests = "Заявки в друзья"
    /// Memory+: тарифы, пробный период, смена тарифа.
    case premium = "Memory+"
    /// Записи, где меня отметили на фото.
    case tagged = "Отметки"
    /// «Капсулы встречи»: запечатанные до встречи послания — мне и от меня.
    case capsules = "Капсулы встречи"
    /// «Созвездие»: мои люди — звёзды, яркость по общим моментам.
    case constellation = "Созвездие"
    /// Статистика автора: просмотры, отклик, подписчики, лучшие записи.
    case stats = "Статистика"

    var title: String { t(rawValue) }
}

/// Страницы настроек за шестерёнкой в профиле. main — сам список настроек.
enum SettingsPage: String, CaseIterable {
    case main = "Настройки"
    case security = "Безопасность"
    case privacy = "Приватность"
    case blacklist = "Чёрный список"
    case notifications = "Уведомления"
    case textSize = "Размер текста"
    case language = "Язык"
    case about = "О приложении"
    case growth = "Друзья и идеи"
    case sounds = "Звуки"
    case wallpaper = "Фон переписок"
    case legal = "Документы"
    /// Гид по Memory: главы → темы с шагами.
    case guide = "Гид по Memory"
    /// Оформление: как в системе, тёмное или светлое.
    case theme = "Оформление"
    /// Качество фото и видео при отправке, загрузки, очередь, кэш.
    case network = "Данные и сеть"
    /// Скрытые слова, фильтр оскорблений и спама.
    case hiddenWords = "Скрытые слова"
    /// Устройства, с которых вошли.
    case devices = "Устройства"

    var title: String { t(rawValue) }
}

/// Связь с сервером — для полоски «нет сети».
enum NetStatus: Equatable {
    case online, offline, serverDown
}

/// Как подгружается старое в ленте.
struct FeedPaging: Equatable {
    var loading = false
    /// Дальше ничего нет.
    var end = false
    /// Показано сохранённое, свежего с сервера ещё не было.
    var fromCache = false
    var cachedAt: Int64 = 0
    /// Не загрузилось: «нет сети», «сервер не отвечает».
    var error: NetError.Kind? = nil
}

/// Разделы полки.
enum ShelfTab: String, CaseIterable, Identifiable {
    case forYou = "Для вас"
    case films = "Кино"
    case books = "Книги"
    case sport = "Спорт"
    case places = "Места"
    case progress = "Права"

    var id: String { rawValue }
    var title: String { t(rawValue) }

    var emoji: String {
        switch self {
        case .forYou: return "✨"
        case .films: return "🎬"
        case .books: return "📖"
        case .sport: return "🏃"
        case .places: return "📍"
        case .progress: return "🔓"
        }
    }
}

/// Что между мной и другим человеком.
enum FriendState: Equatable {
    /// Не друзья, заявок нет.
    case notFriends
    /// Я отправил заявку, ждём ответа.
    case requested
    /// Человек прислал мне заявку.
    case incoming
    /// Друзья.
    case friends
}

/// Открытый товар витрины: группа и товар.
struct ProductKey: Equatable {
    let groupId: Int
    let productId: Int64
}

// Внутри UiState одноимённые свойства заслоняют функции — зовём через эти.
private func computeRunPlan(_ checkIns: [Dated]) -> RunPlan { runPlan(checkIns) }
private func computeMovedKm(_ checkIns: [Dated]) -> Double { movedKm(checkIns) }

/// Всё, что видно на экране. Те же поля и правила, что UiState на Android.
struct UiState: Equatable {
    var tab: AppTab = .feed
    var me: User = Demo.me
    var posts: [Post] = Demo.posts
    var chats: [Chat] = Demo.chats
    /// Открытая переписка поверх вкладки «Чаты»; nil — список чатов.
    var openChatId: Int? = nil
    var notifications = Notifications()
    var privacy = Privacy()
    /// Чёрный список: их записи, комментарии и сообщения не видны.
    var blocked: Set<Int> = []
    /// Комментарии, на которые пожаловались: у пожаловавшегося они скрыты.
    var reportedComments: Set<Int64> = []
    /// Свои значки, смайлы и стикеры из «Студии» — новые первыми.
    var stickers: [Sticker] = []
    /// Записи, закреплённые в профиле (витрина), — до трёх.
    var profilePins: [Int64] = []
    /// «Моя музыка»: треки и плейлисты — только на этом телефоне.
    var tracks: [MusicTrack] = []
    var playlists: [Playlist] = []
    /// Создание своего PRISM — камера, редактор, публикация — поверх всего.
    var creatingPrism = false
    /// Настройки поверх вкладки «Профиль»; nil — закрыты.
    var settingsPage: SettingsPage? = nil
    /// Раздел чужого профиля (записи, друзья) поверх его страницы.
    var personSection: ProfileSection? = nil
    /// Мои друзья — дружба взаимная. Имя поля прежнее (было «подписки»):
    /// так его хранят сохранения. Записи друзей — во вкладке «Истории»,
    /// закрытые профили друзей видны.
    var following: Set<Int> = Demo.following
    var prisms: [Prism] = Demo.prisms
    /// PRISM, с которого открыть вкладку (из «Сохранённого»); nil — с первого.
    var prismStartId: Int64? = nil
    /// Открытое обсуждение записи (в ленте, историях, группе); nil — закрыто.
    var commentsPostId: Int64? = nil
    /// Открытое обсуждение PRISM; nil — закрыто.
    var commentsPrismId: Int64? = nil
    /// Фото или видео на весь экран; nil — не открыто.
    var viewing: Attachment? = nil
    /// Раздел профиля поверх вкладки «Профиль»; nil — сам профиль.
    var profileSection: ProfileSection? = nil
    /// Переписка, из которой открыли страницу человека: «назад» вернёт в неё.
    var returnToChatId: Int? = nil
    var groups: [MemoryGroup] = Demo.groups
    /// Страница человека поверх текущей вкладки; nil — закрыта.
    var openPersonId: Int? = nil
    /// Страница группы поверх вкладки «Группы»; nil — список групп.
    var openGroupId: Int? = nil
    /// Настройки открытой группы — за шестерёнкой.
    var groupSettingsOpen = false
    /// Свои чек-ины: шаблоны, которые человек создал сам.
    var checkInTemplates: [CheckInTemplate] = []
    /// Входящие заявки в друзья ко мне — новые первыми. Имя поля прежнее — для сохранений.
    var followRequests: [Int] = []
    /// Мои исходящие заявки в друзья, пока их не приняли.
    var sentRequests: Set<Int> = []
    /// За какой период уже напомнили об Итогах: «2026-09», «2026».
    var recapNotified: Set<String> = []
    /// Уведомление поверх приложения, пока оно открыто; nil — нет.
    var banner: Nudge? = nil
    /// Итоги: открыт месяц или год.
    var recapPeriod: RecapPeriod = .month
    /// Итоги: на сколько месяцев или лет назад от текущего.
    var recapBack = 0
    /// Вкладка «Вместе»: цели, банк времени, дневники, миссии, клады, вылазки, рисунок, обмен.
    var together: TogetherState = TogetherDemo.initial()
    /// Открытый раздел вкладки «Вместе».
    var togetherSection: TogetherSection = .challenges
    /// Полка: отметки без записи в ленте — любимое при знакомстве, «хочу посмотреть».
    var shelfMarks: [ShelfMark] = []
    /// Рекомендации, от которых отказались («не моё»): ключи «film:дюна».
    var dismissedRecs: Set<String> = []
    /// Отклик на только что отмеченный чек-ин; nil — не показываем.
    var echo: CheckInEcho? = nil
    /// Журнал событий роста: приглашения, карточки, чек-ины.
    var growth: [GrowthEvent] = []
    /// Кто вас позвал в Memory (по ссылке).
    var invitedBy: Invite? = nil
    /// Приглашение, по которому только что открыли приложение: показать, к чему зовут.
    var openedInvite: Invite? = nil
    /// День, когда закрыли «В этот день»: «2026-10-12».
    var memorySeen: String = ""
    /// Полка: открытый раздел.
    var shelfTab: ShelfTab = .films
    /// Коллекции стикеров, как наборы в iOS.
    var stickerPacks: [StickerPack] = []
    /// Общий фон переписок.
    var backdrop: Backdrop = Backdrop.default
    /// Недавние гифки — первыми в выборе.
    var recentGifs: [Attachment] = []
    /// Жалобы, которые ждут отправки модераторам (с сервером — уйдут им).
    var reports: [Report] = []
    /// На что сейчас жалуются: открыт выбор причины.
    var reporting: ReportTarget? = nil
    /// Открытый документ: соглашение, политика, правила…
    var legalDoc: LegalDoc? = nil
    /// Открытый товар витрины: группа и товар; nil — нет.
    var openProduct: ProductKey? = nil
    /// Гид: открытая глава; nil — список глав.
    var guideChapter: String? = nil
    /// Прочитанные темы гида: «глава/тема».
    var guideRead: Set<String> = []
    /// Карточку гида в ленте скрыли.
    var guideHidden = false
    /// Вкладка, из которой открыли гид (не из настроек): «назад» вернёт в неё.
    var guideReturn: AppTab? = nil
    /// Подписка Memory+ — как хранится.
    var subscription = MemorySubscription()
    /// Какой тариф действует сейчас (закончившаяся подписка — free). Обновляет refreshPlan().
    var plan: PlanTier = Premium.enabled ? .free : Premium.openTier
    /// Шторка «Это в Memory+»: что пытались открыть без подписки.
    var paywall: PremiumFeature? = nil
    /// Лента активности: «нравится», комментарии, упоминания, заявки — новые сверху.
    var activity: [ActivityItem] = []
    /// Когда ленту активности открывали в последний раз: что позже — «новое».
    var activitySeen: Date = Date(timeIntervalSince1970: 0)
    /// Открыта лента активности.
    var activityOpen = false
    /// Открыт поиск и что в нём набрано.
    var searchOpen = false
    var searchQuery = ""
    /// Недавние запросы — новые первыми.
    var searchHistory: [String] = []
    /// Открытая по ссылке запись — отдельным экраном.
    var openPostId: Int64? = nil
    /// Своя запись, которую сейчас правят.
    var editingPostId: Int64? = nil
    /// Эфиры друзей, которые идут сейчас.
    var lives: [LiveStream] = []
    /// Свой эфир, пока он идёт.
    var myLive: LiveStream? = nil
    /// Какой эфир открыт на экране (свой или друга).
    var watchingLiveId: Int64? = nil
    /// Открыт запуск эфира: название и кто видит.
    var liveStarting = false
    /// Итог только что закончившегося своего эфира.
    var liveSummary: LiveStream? = nil
    /// Ведущий нажал «назад» — спросить, закончить ли эфир.
    var confirmEndLive = false
    /// Истории: свои (и в архиве) и друзей — за сутки и из «Актуального».
    var stories: [Story] = []
    /// Какие истории я уже смотрел.
    var seenStories: Set<Int64> = []
    /// «Близкие друзья»: им видны истории «для близких».
    var closeFriends: Set<Int> = []
    /// «Актуальное»: свои подборки и подборки друзей.
    var highlights: [Highlight] = []
    /// Открыт просмотр историй.
    var storyViewer: StoryViewer? = nil
    /// Открыта новая история.
    var storyComposer = false
    /// Кто посмотрел мою историю — открыт список.
    var storyViewersOf: Int64? = nil
    /// История звонков.
    var callLog: [CallRecord] = []
    /// Чужие чек-ины, где я подтвердил «были вместе»: засчитаны и мне.
    var witnessed: [WitnessedCheckIn] = []
    /// Чек-ины друзей, где меня отметили «вместе с», а я ещё не ответил.
    var witnessRequests: [Post] = []
    /// Черновики записей — только на телефоне, новые первыми.
    var drafts: [PostDraft] = []
    /// Открытый живой чат группы; nil — закрыт.
    var liveRoom: LiveRoom? = nil
    /// Открытые «Заметки читателей» к записи; nil — закрыты.
    var notesSheet: NotesSheet? = nil
    /// Расшифровки голосовых и видео: ключ вложения → текст (хранится на телефоне).
    var transcripts: [String: String] = [:]
    /// Идущие и неудачные расшифровки — только пока приложение открыто.
    var transcribing: [String: TranscriptState] = [:]
    /// Статистика автора (загружена для statsDays); nil — ещё нет.
    var authorStats: AuthorStats? = nil
    var statsDays: Int = 7
    var statsLoading: Bool = false
    /// «Мгновения» друзей (с сервера; без сервера — демо).
    var moments: [Moment] = Moments.demo(Date())
    /// Моё мгновение (хранится на телефоне; на сервере — тоже).
    var myMoment: Moment? = nil
    /// Какая лента открыта: «friends», «foryou» или «custom:<номер>» (хранится).
    var feedChoice: String = FeedChoice.friends.key
    /// Свои ленты — по правилам (хранятся).
    var customFeeds: [CustomFeed] = []
    /// «Почему я это вижу» — открыто у этой записи.
    var whyPostId: Int64? = nil
    /// Редактор своей ленты: 0 — новая, номер — правка; nil — закрыт.
    var feedEditorId: Int64? = nil
    /// «Капсулы встречи»: отправленные и полученные.
    var capsules: [MeetingCapsule] = []
    /// Серии, которых жду: номер серии → до какой части уже сказали.
    var seriesKnown: [Int64: Int] = [:]
    /// Открыта серия — лист с частями.
    var openSeriesId: Int64? = nil
    /// Части открытой серии с сервера (на телефоне могут быть не все).
    var seriesRemote: [Post] = []
    /// «Лента с концом»: время самой свежей записи, до которой дочитали (хранится).
    var feedSeenAt: Date? = nil
    /// Отметка этого запуска: что свежее — «новое» (не двигается, пока листаете).
    var feedMark: Date? = nil
    /// Уже виденное под отметкой развернули.
    var feedShowSeen = false
    /// Растёт, когда отложенная запись вышла: ленты перерисовываются.
    var scheduleTick: Int = 0
    /// Звонок, который идёт сейчас.
    var call: ActiveCall? = nil
    /// Репост: какую запись репостят (открыта шторка).
    var repostingPostId: Int64? = nil
    /// «Отправить в чат»: какую запись отправляют (открыт выбор переписки).
    var sharingPostId: Int64? = nil
    /// «Отправить» у истории или PRISM: что отправляют (открыт выбор переписки).
    var sharingStoryId: Int64? = nil
    var sharingPrismId: Int64? = nil
    /// Связь: есть, нет сети, сервер не отвечает.
    var netStatus: NetStatus = .online
    /// Старые записи ленты — подгружены с сервера (или из кэша) страницами.
    var olderFeed: [Post] = []
    /// Справочник людей с сервера сменился (Directory.version) — перерисовать.
    var peopleVersion: Int = 0
    var feedPaging = FeedPaging()
    /// «Интересное»: записи людей, на которых вы не подписаны (с сервера, страницами).
    var explore: [Post] = []
    var explorePaging = FeedPaging()
    /// Настоящий сервер (а не встроенный демо): есть плашка «Войдите на сервер», удаление там.
    var serverMode: Bool = false
    /// Записи людей с сервера на их страницах (по номеру человека).
    var personPosts: [Int: [Post]] = [:]
    /// Загрузки фото и видео: что идёт, что ждёт, что на паузе.
    var uploads: [UploadJob] = []
    /// Сколько действий ждут отправки.
    var outboxCount = 0
    /// Качество отправки (настройка телефона — DevicePrefs).
    var mediaQuality: MediaQuality = .standard
    /// Демо: «как будто нет сети» — проверить очередь и кэш.
    var demoOffline = false
    /// Сколько места занимает сохранённое для офлайна.
    var cacheBytes: Int64 = 0
    /// Что сказать о сети: «запись не отправлена» и т. п.; nil — нечего.
    var netNotice: String? = nil
    /// Устройства, с которых вошли в аккаунт.
    var devices: [DeviceInfo] = []
    /// Короткое сообщение внизу экрана («Слишком часто…»); nil — нечего.
    var notice: String? = nil
    /// Вход на сервер закрыт (вышли с этого устройства на другом) — нужно войти снова.
    var signedOut = false
    /// Сервер просит код второго фактора, чтобы войти (карточка входа спросит его).
    var twoFactorNeeded = false
    /// Двухфакторный вход в «Безопасности»; nil — ещё не узнали у сервера.
    var twoFactor: TwoFactorUi? = nil

    /// Кружки историй друзей (свой — отдельно).
    func storyCircles(_ now: Date) -> [StoryCircle] {
        Stories.rings(
            stories.filter { st in
                following.contains(st.authorId) && !blocked.contains(st.authorId)
                    && Stories.visible(st, viewerId: me.id, isFriend: true, inAuthorsClose: true)
            },
            Demo.people, meId: me.id, seen: seenStories, now: now
        )
    }

    /// Свои истории за сутки — по порядку.
    func myActiveStories(_ now: Date) -> [Story] {
        stories.filter { $0.authorId == me.id && $0.active(now) }.stableSorted { $0.createdAt < $1.createdAt }
    }

    /// Архив своих историй — новые сверху.
    var storyArchive: [Story] {
        stories.filter { $0.authorId == me.id }.stableSorted { $0.createdAt > $1.createdAt }
    }

    func highlightsOf(_ userId: Int) -> [Highlight] { highlights.filter { $0.ownerId == userId && !$0.storyIds.isEmpty } }

    func story(_ id: Int64) -> Story? { stories.first { $0.id == id } }

    /// Эфир на экране.
    var watchingLive: LiveStream? {
        guard let id = watchingLiveId else { return nil }
        if let mine = myLive, mine.id == id { return mine }
        return lives.first { $0.id == id }
    }

    /// Эфиры, которые можно смотреть: без заблокированных.
    var visibleLives: [LiveStream] { lives.filter { $0.live && !blocked.contains($0.hostId) } }

    /// Люди, которых можно найти и упомянуть: все, кроме себя и заблокированных.
    var searchablePeople: [User] { knownPeople.filter { !blocked.contains($0.id) } }

    /// Все, кого знает телефон: демо-люди и люди с сервера.
    var knownPeople: [User] {
        let server: [User] = Directory.all()
        var seen: Set<Int> = []
        var out: [User] = []
        for u in Demo.people + server where seen.insert(u.id).inserted {
            out.append(u)
        }
        return out
    }

    /// Записи, которые можно найти: лента, свои и группы.
    var searchablePosts: [Post] {
        var seen = Set<Int64>()
        return (feed + groups.flatMap(\.posts)).filter { !blocked.contains($0.author.id) && seen.insert($0.id).inserted }
    }

    /// Результаты текущего запроса.
    var searchResults: SearchResults { Search.all(searchQuery, searchablePeople, searchablePosts, groups) }

    /// Новых событий в ленте активности — точка на колокольчике.
    var activityUnread: Int { Activity.unread(activity, activitySeen, blocked: blocked) }

    /// Полка — собирается сама из чек-инов и отметок.
    var shelf: Shelf { Shelf.build(myCheckIns, shelfMarks) }
    /// Свои чек-ины и подтверждённые «были вместе».
    var myCheckIns: [Dated] { posts.datedCheckIns(me.id, witnessed: witnessed) }
    /// Подборка: kind — «film» или «book».
    func recommendations(_ kind: String, limit: Int = 6, shelf precomputed: Shelf? = nil) -> [Recommendation] {
        // Персональные рекомендации выключены в «Приватности» — ничего не подбираем
        if !privacy.personalRecs { return [] }
        let shelf = precomputed ?? self.shelf
        return recommend(shelf.rated, exclude: shelf.keys.union(dismissedRecs),
                         friends: DemoTaste.ratings.filter { !blocked.contains($0.key) }, kind: kind, limit: limit)
    }
    var runPlan: RunPlan { computeRunPlan(myCheckIns) }
    var unlocks: [UnlockProgress] { unlockProgress(together, me.id) }
    func unlocked(_ u: Unlock) -> Bool { together.unlocked(u, meId: me.id) }
    var movedKm: Double { computeMovedKm(myCheckIns) }
    var inviteCode: String { Invites.code(me.handle) }

    var openPerson: User? { openPersonId.flatMap { Demo.person($0) } }
    var openGroup: MemoryGroup? { groups.first { $0.id == openGroupId } }
    var myGroups: [MemoryGroup] { groups.filter { $0.joined } }
    func postsOf(_ userId: Int) -> [Post] {
        let own: [Post] = posts.filter { $0.author.id == userId && !$0.scheduled() }
        let ids = Set(own.map(\.id))
        let more: [Post] = (personPosts[userId] ?? []).filter { !ids.contains($0.id) }
        return own + more
    }
    var openChat: Chat? { chats.first { $0.id == openChatId } }
    /// Счётчик на вкладке «Чаты»: переписки без звука и запросы на переписку не считаются.
    var unreadTotal: Int { chats.filter { !$0.muted && !$0.request }.reduce(0) { $0 + $1.unread } }
    /// Список чатов: закреплённые сверху, остальные — по последнему сообщению. Без запросов.
    var chatList: [Chat] {
        let visible: [Chat] = chats.filter { !$0.request }
        return visible.filter(\.onTop) + visible.filter { !$0.onTop }
    }
    /// Запросы на переписку: написали не друзья.
    var requestChats: [Chat] { chats.filter(\.request) }

    /// Скрыть ли текст фильтром (скрытые слова, оскорбления, спам): своё и
    /// сказанное другом в переписке на двоих — не скрываем.
    func hiddenReason(_ text: String, _ authorId: Int, chat: Chat? = nil) -> HiddenReason? {
        if authorId == me.id || authorId == AppModel.systemAuthor { return nil }
        if let chat, !chat.isGroup, !chat.request, following.contains(chat.peer.id) { return nil }
        return Moderation.check(text, privacy.moderation)
    }

    /// «Вера печатает…», «Вера и Марк печатают…» — для группы; для двоих — просто «печатает…».
    func typingTitle(_ chat: Chat) -> String? {
        let meId = me.id
        let ids: [Int] = chat.typingIds.filter { $0 != meId }.sorted()
        if ids.isEmpty { return chat.typing ? t("печатает…") : nil }
        if !chat.isGroup { return t("печатает…") }
        let names: [String] = ids.compactMap { Demo.person($0)?.firstName }
        if names.isEmpty { return t("печатает…") }
        if names.count == 1 { return tf("%s печатает…", names[0]) }
        return tf("%s и %s печатают…", names[0], names[1])
    }
    /// Лента без записей тех, кто в чёрном списке, и без записей закрытых
    /// профилей тех, кто вам не друг.
    var feed: [Post] { posts.filter { !blocked.contains($0.author.id) && canSee($0.author) && !$0.scheduled() } }
    /// Свои отложенные записи — по времени выхода.
    var scheduledPosts: [Post] {
        posts.filter { $0.author.id == me.id && $0.scheduled() }.sorted { ($0.publishAt ?? .distantPast) < ($1.publishAt ?? .distantPast) }
    }
    /// Лента целиком: свежее с телефона, ниже — старое с сервера (без повторов и заблокированных).
    var feedWithOlder: [Post] {
        let local = feed
        let ids = Set(local.map(\.id))
        let older = olderFeed.filter { !ids.contains($0.id) && !blocked.contains($0.author.id) && canSee($0.author) }
        return local + older
    }

    /// Прогресс отправки записи или сообщения по ключу очереди (0…1); нет загрузок — nil.
    func uploadProgress(_ owner: String) -> Float? {
        let mine = uploads.filter { $0.owner == owner }
        if mine.isEmpty { return nil }
        var total: Int64 = 0
        var done: Int64 = 0
        for job in mine {
            let size = max(job.size, 1)
            total += size
            done += job.state == .done ? size : job.offset
        }
        let ratio = Float(done) / Float(total)
        return min(max(ratio, 0), 1)
    }
    /// Записи человека видны: профиль открыт, вы друзья или это вы.
    /// Закрытость берётся из демо-данных: в сохранённых записях автор может быть старым.
    func canSee(_ user: User) -> Bool {
        let closed = Demo.person(user.id)?.closed ?? user.closed
        return !closed || following.contains(user.id) || user.id == me.id
    }
    /// Люди, приславшие мне заявку в друзья.
    var requestPeople: [User] { followRequests.compactMap { Demo.person($0) } }
    /// Люди, которым я отправил заявку в друзья.
    var sentRequestPeople: [User] { sentRequests.sorted().compactMap { Demo.person($0) } }
    /// Что между мной и человеком: друзья, заявка от меня, заявка ко мне или ничего.
    func friendState(_ userId: Int) -> FriendState {
        if following.contains(userId) { return .friends }
        if sentRequests.contains(userId) { return .requested }
        if followRequests.contains(userId) { return .incoming }
        return .notFriends
    }
    var blockedPeople: [User] { knownPeople.filter { blocked.contains($0.id) } }
    func isBlocked(_ userId: Int) -> Bool { blocked.contains(userId) }
    /// Друзья другого человека. Сервера нет, поэтому видны только знакомые
    /// по демо-данным — и вы, если вы друзья.
    func friendsOf(_ user: User) -> [User] {
        let you: [User] = following.contains(user.id) ? [me] : []
        return you + Demo.people.filter { $0.id != user.id && !blocked.contains($0.id) }
    }
    var myPosts: [Post] { posts.filter { $0.author.id == me.id } }
    /// Вкладка «Истории» под кружками: свои записи и записи друзей — новые сверху, как и в ленте.
    var friendPosts: [Post] {
        posts.filter { (following.contains($0.author.id) || $0.author.id == me.id) && !blocked.contains($0.author.id) && !$0.scheduled() }
    }
    /// Мои друзья — люди.
    var friends: [User] { knownPeople.filter { following.contains($0.id) } }
    /// Живые мгновения друзей — над чатами, свежие первыми.
    var momentsShown: [Moment] {
        Moments.active(moments.filter { $0.userId != me.id && !blocked.contains($0.userId) }, now: Date())
    }
    /// Моё — пока не прошли сутки.
    var myMomentShown: Moment? {
        guard let m = myMoment, Date().timeIntervalSince(m.createdAt) < Moments.ttl else { return nil }
        return m
    }
    /// Мои серии — для «Продолжение следует…».
    var mySeries: [SeriesRef] { Series.mine(posts, meId: me.id) }
    /// Запечатанные капсулы, которые ждут меня.
    var sealedForMe: Int { capsules.filter { $0.sealed && $0.toId == me.id }.count }
    /// Записи, где меня отметили на фото, — «Отметки» в профиле.
    var taggedPosts: [Post] {
        var seen = Set<Int64>()
        let epoch = Date(timeIntervalSince1970: 0)
        return (posts + groups.flatMap(\.posts))
            .filter { p in !blocked.contains(p.author.id) && p.media.contains { a in a.tags.contains { $0.userId == me.id } } }
            .filter { seen.insert($0.id).inserted }
            .stableSorted { ($0.createdAt ?? epoch) > ($1.createdAt ?? epoch) }
    }
    /// «Сохранённое» в профиле: PRISM в закладках.
    var savedPrisms: [Prism] { prisms.filter { $0.saved } }
    func track(_ id: String) -> MusicTrack? { tracks.first { $0.id == id } }
    func playlistTracks(_ playlist: Playlist) -> [MusicTrack] { playlist.trackIds.compactMap { track($0) } }
    /// Запись по номеру — в ленте или в группе: для обсуждения.
    func findPost(_ id: Int64) -> Post? {
        if let post = posts.first(where: { $0.id == id }) { return post }
        for g in groups {
            if let post = g.posts.first(where: { $0.id == id }) { return post }
        }
        if let post = olderFeed.first(where: { $0.id == id }) { return post }
        if let post = explore.first(where: { $0.id == id }) { return post }
        for list in personPosts.values {
            if let post = list.first(where: { $0.id == id }) { return post }
        }
        return seriesRemote.first(where: { $0.id == id })
    }

    /// «Интересное» без заблокированных, без друзей и без того, что уже в ленте.
    var exploreVisible: [Post] {
        let ids = Set(feedWithOlder.map(\.id))
        return explore.filter { p in
            !ids.contains(p.id) && !blocked.contains(p.author.id) && !following.contains(p.author.id)
        }
    }
    func findPrism(_ id: Int64) -> Prism? { prisms.first { $0.id == id } }
    /// Товар витрины по группе и номеру.
    func findProduct(_ groupId: Int, _ productId: Int64) -> Product? {
        groups.first { $0.id == groupId }?.shop.first { $0.id == productId }
    }

    /// Новое имя и сведения — во всех своих записях и комментариях.
    mutating func applyMe(_ me: User) {
        self.me = me
        func fixComments(_ list: [Comment]) -> [Comment] {
            list.map { c in
                var c = c
                if c.author.id == me.id { c.author = me }
                return c
            }
        }
        func fix(_ post: Post) -> Post {
            var p = post
            if p.author.id == me.id { p.author = me }
            p.commentList = fixComments(p.commentList)
            return p
        }
        posts = posts.map(fix)
        groups = groups.map { g in
            var g = g
            g.posts = g.posts.map(fix)
            return g
        }
        prisms = prisms.map { p in
            var p = p
            p.commentList = fixComments(p.commentList)
            return p
        }
    }
}

/// Сохраняемая часть состояния (см. StateStore).
/// Двухфакторный вход — что показывает «Безопасность». setupSecret/Uri — идёт
/// настройка; recovery — новые резервные коды, показываются один раз.
struct TwoFactorUi: Equatable {
    var enabled = false
    var recoveryLeft = 0
    var setupSecret = ""
    var setupUri = ""
    var recovery: [String] = []
    var busy = false
    var error: String? = nil
}

struct Snapshot: Codable, Equatable {
    var version: Int = Snapshot.currentVersion
    var posts: [Post]
    var chats: [Chat]
    var groups: [MemoryGroup]
    var prisms: [Prism]
    var following: Set<Int>
    var notifications: Bool
    var nextId: Int64
    /// Новые поля — необязательные: старые файлы читаются без них.
    var notify: Notifications? = nil
    var privacy: Privacy? = nil
    var blocked: Set<Int>? = nil
    var tracks: [MusicTrack]? = nil
    var playlists: [Playlist]? = nil
    var reportedComments: Set<Int64>? = nil
    var stickers: [Sticker]? = nil
    var profilePins: [Int64]? = nil
    var checkInTemplates: [CheckInTemplate]? = nil
    /// Входящие заявки в друзья — новые первыми.
    var followRequests: [Int]? = nil
    /// Из старых файлов: «одобренные подписчики» — теперь друзья (сливаются
    /// в following при восстановлении). Больше не записывается.
    var approvedFollowers: Set<Int>? = nil
    /// Мои отправленные заявки в друзья.
    var sentRequests: Set<Int>? = nil
    var recapNotified: Set<String>? = nil
    var together: TogetherState? = nil
    var shelfMarks: [ShelfMark]? = nil
    var dismissedRecs: Set<String>? = nil
    var growth: [GrowthEvent]? = nil
    var invitedBy: Invite? = nil
    var memorySeen: String? = nil
    var stickerPacks: [StickerPack]? = nil
    var backdrop: Backdrop? = nil
    var recentGifs: [Attachment]? = nil
    var reports: [Report]? = nil
    /// Прочитанные темы гида и скрытая карточка гида в ленте.
    var guideRead: [String]? = nil
    var guideHidden: Bool? = nil
    /// Подписка Memory+.
    var subscription: MemorySubscription? = nil
    /// Лента активности (непонятные события новых версий пропускаются), когда её смотрели, история поиска.
    var activity: LossyList<ActivityItem>? = nil
    var activitySeen: Date? = nil
    var searchHistory: [String]? = nil
    /// Истории, просмотренные, «Близкие друзья», «Актуальное», история звонков.
    var stories: [Story]? = nil
    var seenStories: Set<Int64>? = nil
    var closeFriends: Set<Int>? = nil
    var highlights: [Highlight]? = nil
    var callLog: [CallRecord]? = nil
    /// Подтверждённые «были вместе» — засчитаны и мне.
    var witnessed: [WitnessedCheckIn]? = nil
    /// Черновики записей.
    var drafts: [PostDraft]? = nil
    /// «Лента с концом»: до какой записи дочитали.
    var feedSeenAt: Date? = nil
    /// «Капсулы встречи».
    var capsules: [MeetingCapsule]? = nil
    /// Серии, которых жду (номер → до какой части сказали).
    var seriesKnown: [Int64: Int]? = nil
    /// Расшифровки голосовых и видео.
    var transcripts: [String: String]? = nil
    /// Какая лента открыта и свои ленты.
    var feedChoice: String? = nil
    var customFeeds: [CustomFeed]? = nil
    /// Моё мгновение.
    var myMoment: Moment? = nil
    /// Люди с сервера (Directory): кого встретили в ленте, переписках, поиске.
    var people: [DirectoryEntry]? = nil

    /// Меняется, когда меняется устройство файла: старый файл тогда не читается.
    static let currentVersion = 1
}

/// Состояние всего приложения.
///
/// Как на Android: одно состояние и свой простой переход между экранами
/// без NavigationStack — экранов мало, и так переходы видны целиком.
@Observable
final class AppModel {
    var state = UiState()

    /// Задержки демо-ответа в чате; в тестах — нулевые.
    var replyDelays: (typing: Double, reply: Double) = (0.7, 1.5)

    /// Сколько фото и видео можно приложить к одной записи или сообщению.
    static let maxMedia = 10
    /// Сколько записей можно закрепить в витрине профиля.
    static let maxPins = 3
    /// Сколько фото у товара витрины.
    static let maxProductPhotos = 5
    /// Служебные строки переписки (не человек): «Вы создали группу».
    static let systemAuthor = -1
    /// Демо: номера переписок, которые начинают незнакомые.
    static let strangerChatBase = 2_000_000

    @ObservationIgnored private var nextId: Int64 = 10_000
    @ObservationIgnored private var replyIndex = 0
    /// Часы — для времени своих записей и комментариев; в тестах подменяются.
    @ObservationIgnored private let clock: () -> Date
    /// Демо-собеседник отвечает на сообщения; в тестах можно выключить.
    @ObservationIgnored private let demoReplies: Bool

    init(clock: @escaping () -> Date = { Date() }, demoReplies: Bool = true) {
        self.clock = clock
        self.demoReplies = demoReplies
        net = makeDemoNet()
        feedPager = net.feedPager()
        explorePager = net.explorePager()
        // Демо-сеть по умолчанию (и в тестах) — тоже с живым каналом
        connectRealtime()
    }

    private func newId() -> Int64 {
        nextId += 1
        return nextId
    }

    // MARK: - Навигация

    func selectTab(_ tab: AppTab) {
        flushViews()
        if serverMode && demoReplies {
            if tab == .prism {
                Task { @MainActor [weak self] in try? await self?.syncPrisms() }
            } else if tab == .groups {
                Task { @MainActor [weak self] in try? await self?.syncCommunities() }
            }
        }
        state.openChatId = tab == .chats ? state.openChatId : nil
        state.openGroupId = tab == .groups ? state.openGroupId : nil
        state.groupSettingsOpen = false
        state.openPersonId = nil
        state.personSection = nil
        state.returnToChatId = nil
        // Нажатие на «Профиль» внизу всегда ведёт на сам профиль
        state.profileSection = nil
        state.settingsPage = nil
        state.openProduct = nil
        state.guideChapter = nil
        state.guideReturn = nil
        state.tab = tab
    }

    /// Раздел профиля: нажатие на «записи», «друзья», «группы» или «Сохранённое».
    func openProfileSection(_ section: ProfileSection) {
        // Поверх может быть переписка, группа или настройки — уходят, иначе раздел не виден
        state.tab = .profile
        state.openPersonId = nil
        state.personSection = nil
        state.settingsPage = nil
        state.openChatId = nil
        state.openGroupId = nil
        state.groupSettingsOpen = false
        state.profileSection = section
        if section == .stats { loadStats() }
    }

    func closeProfileSection() {
        flushViews()
        state.profileSection = nil
    }

    /// Настройки: шестерёнка в профиле открывает список, пункт списка — свою страницу.
    func openSettings(_ page: SettingsPage = .main) {
        state.tab = .profile
        state.profileSection = nil
        state.openPersonId = nil
        state.openChatId = nil
        state.openGroupId = nil
        state.groupSettingsOpen = false
        state.openProduct = nil
        state.guideChapter = nil
        state.guideReturn = nil
        state.settingsPage = page
    }

    /// «Назад» в настройках: со страницы — в список, из списка — в профиль.
    /// В гиде: из главы — к списку глав; гид, открытый из ленты, — обратно в ленту.
    func settingsBack() {
        if state.settingsPage == .guide && state.guideChapter != nil {
            state.guideChapter = nil
        } else if state.settingsPage == .guide, let from = state.guideReturn {
            state.settingsPage = nil
            state.tab = from
            state.guideReturn = nil
        } else {
            state.settingsPage = state.settingsPage == .main ? nil : .main
        }
    }

    // MARK: - Гид

    /// Гид: список глав или сразу глава. Открытый не из настроек помнит, куда вернуться.
    func openGuide(_ chapterId: String? = nil) {
        let from: AppTab? = state.settingsPage == nil ? state.tab : nil
        openSettings(.guide)
        state.guideChapter = Guide.chapter(chapterId)?.id
        state.guideReturn = from
    }

    func openGuideChapter(_ chapterId: String) {
        guard Guide.chapter(chapterId) != nil else { return }
        state.guideChapter = chapterId
    }

    func closeGuideChapter() {
        state.guideChapter = nil
    }

    /// Тему раскрыли — она прочитана.
    func markGuideRead(_ chapter: GuideChapter, _ topic: GuideTopic) {
        let key = chapter.key(topic)
        if state.guideRead.contains(key) { return }
        state.guideRead.insert(key)
    }

    /// Убрать карточку гида из ленты; сам гид остаётся в настройках.
    func hideGuideCard() {
        state.guideHidden = true
    }

    /// Кнопка темы «Открыть …»: туда, о чём тема.
    func guideGo(_ action: GuideAction) {
        switch action {
        case .feed: selectTab(.feed)
        case .stories: selectTab(.stories)
        case .prism: selectTab(.prism)
        case .newPrism:
            selectTab(.prism)
            openPrismCreator()
        case .chats:
            selectTab(.chats)
            state.openChatId = nil
        case .groups:
            selectTab(.groups)
            state.openGroupId = nil
        case .together: selectTab(.together)
        case .profile: selectTab(.profile)
        case .friends: openProfileSection(.friends)
        case .requests: openProfileSection(.requests)
        case .saved: openProfileSection(.saved)
        case .music: openProfileSection(.music)
        case .studio: openProfileSection(.stickers)
        case .shelf: openProfileSection(.shelf)
        case .recap: openProfileSection(.recap)
        case .settings: openSettings(.main)
        case .privacy: openSettings(.privacy)
        case .security: openSettings(.security)
        case .blacklist: openSettings(.blacklist)
        case .notifications: openSettings(.notifications)
        case .sounds: openSettings(.sounds)
        case .wallpaper: openSettings(.wallpaper)
        case .language: openSettings(.language)
        case .legal: openSettings(.legal)
        case .growth: openSettings(.growth)
        case .premium: openPremium()
        }
    }

    // MARK: - Memory+

    /// Тариф, который действует сейчас.
    func plan() -> PlanTier { Premium.enabled ? state.subscription.tierAt(clock()) : Premium.openTier }

    /// Есть ли доступ к премиум-функции — без шторки.
    func has(_ feature: PremiumFeature) -> Bool { plan().covers(feature.tier) }

    /// Проверка перед премиум-действием: есть доступ — true; нет —
    /// открывается шторка «Это в Memory+» и ответ false.
    @discardableResult
    func require(_ feature: PremiumFeature) -> Bool {
        if !Premium.enabled { return true }
        refreshPlan()
        if has(feature) { return true }
        state.paywall = feature
        return false
    }

    func closePaywall() {
        state.paywall = nil
    }

    /// Экран «Memory+» в профиле: тарифы, пробный период, смена тарифа.
    func openPremium() {
        if !Premium.enabled { return }
        refreshPlan()
        state.paywall = nil
        openProfileSection(.premium)
    }

    /// Сверить подписку с часами: закончилась — тариф бесплатный.
    /// Оплаченная с продлением в демо продлевается сама — так сделает магазин.
    func refreshPlan() {
        let now = clock()
        var sub = state.subscription
        if sub.tier != .free && !sub.active(now) && sub.autoRenew && !sub.trial {
            var until = sub.until
            while until <= now { until = until.addingTimeInterval(Double(sub.period.days) * daySeconds) }
            sub.until = until
        }
        let tier = Premium.enabled ? sub.tierAt(now) : Premium.openTier
        // Без лишних изменений состояния — экраны не перерисовываются зря
        if sub != state.subscription { state.subscription = sub }
        if tier != state.plan { state.plan = tier }
    }

    /// Пробный период — 3 дня, один раз на аккаунт, на любой тариф.
    /// Ответ — текст ошибки или nil.
    @discardableResult
    func startTrial(_ tier: PlanTier) -> String? {
        if tier == .free { return t("Выберите тариф") }
        let now = clock()
        let s = state.subscription
        if s.trialUsed { return t("Пробный период уже использован") }
        if s.active(now) && !s.trial { return t("Подписка уже оформлена") }
        state.subscription = MemorySubscription(
            tier: tier, period: .month, until: now.addingTimeInterval(Double(Premium.trialDays) * daySeconds),
            trial: true, autoRenew: false, trialUsed: true
        )
        state.paywall = nil
        refreshPlan()
        return nil
    }

    /// Оформить или сменить тариф и срок. Новый действует сразу, срок
    /// считается заново. Пока оплата демонстрационная — деньги не списываются.
    func subscribe(_ tier: PlanTier, _ period: BillingPeriod) {
        if tier == .free {
            cancelRenewal()
            return
        }
        let now = clock()
        state.subscription = MemorySubscription(
            tier: tier, period: period, until: now.addingTimeInterval(Double(period.days) * daySeconds),
            trial: false, autoRenew: true, trialUsed: state.subscription.trialUsed
        )
        state.paywall = nil
        refreshPlan()
    }

    /// Отменить продление: премиум работает до конца срока.
    func cancelRenewal() {
        if state.subscription.trial { return }
        state.subscription.autoRenew = false
    }

    /// Вернуть продление, пока срок не кончился.
    func resumeRenewal() {
        let sub = state.subscription
        if sub.trial || !sub.active(clock()) { return }
        state.subscription.autoRenew = true
    }

    /// Записи или друзья другого человека — нажатием на счётчик на его странице.
    func openPersonSection(_ section: ProfileSection) {
        state.personSection = section
    }

    func closePersonSection() {
        state.personSection = nil
    }

    /// Страница автора. Своё имя ведёт в «Профиль». Из переписки страница
    /// открывается сразу поверх неё, а «назад» возвращает в переписку.
    func openPerson(_ userId: Int) {
        if userId == state.me.id {
            selectTab(.profile)
            return
        }
        if let chatId = state.openChatId {
            state.returnToChatId = chatId
            state.openChatId = nil
        }
        state.personSection = nil
        state.openPersonId = userId
        if serverMode && demoReplies && isServerPerson(userId) {
            Task { @MainActor [weak self] in await self?.loadPerson(userId) }
        }
    }

    /// Страница человека с сервера: его записи и «Актуальное».
    @MainActor func loadPerson(_ userId: Int) async {
        let n = net
        if let hs = try? await n.api.highlights(userId) {
            var s = state
            let known = Set(s.stories.map(\.id))
            let others: [Highlight] = s.highlights.filter { $0.ownerId != userId }
            s.highlights = others + hs.highlights
            s.stories += hs.stories.filter { !known.contains($0.id) }
            state = s
            await fetchStoryMedia(hs.stories)
        }
        guard let page = try? await n.api.userPosts(userId, nil, limit: 30) else { return }
        state.personPosts[userId] = withLocalMedia(page.items)
        peopleChanged()
    }

    /// Фото и видео историй с сервера — скачать и показывать копию.
    @MainActor private func fetchStoryMedia(_ stories: [Story]) async {
        let n = net
        for st in stories {
            guard let a = st.media, n.isRemote(a.fileName) else { continue }
            guard let f = try? await n.fetchMedia(a.fileName, ext: AppModel.mediaExt(a)) else { continue }
            let ref = n.mediaRef(f)
            let storyId = st.id
            state.stories = state.stories.map { x -> Story in
                guard x.id == storyId else { return x }
                var y = x
                y.media?.fileName = ref
                return y
            }
        }
    }

    func closePerson() {
        state.openPersonId = nil
        state.personSection = nil
        if let chatId = state.returnToChatId {
            state.openChatId = chatId
            state.returnToChatId = nil
        }
    }

    /// «Назад»: переписка → страница человека → группа → лента.
    /// true — обработано внутри приложения.
    @discardableResult
    func back() -> Bool {
        if state.creatingPrism { closePrismCreator(); return true }
        // Во время звонка «назад» не сбрасывает звонок — для этого красная кнопка
        if state.call != nil { return true }
        if state.storyViewersOf != nil { closeStoryViewers(); return true }
        if state.storyViewer != nil { closeStories(); return true }
        if state.storyComposer { closeStoryComposer(); return true }
        if state.repostingPostId != nil || state.sharingPostId != nil { closeRepost(); return true }
        if state.sharingStoryId != nil || state.sharingPrismId != nil { closeRepost(); return true }
        // «Назад» у ведущего эфира — вопрос «Закончить эфир?», а не выход
        if let watching = state.watchingLiveId, state.myLive?.id == watching { state.confirmEndLive = true; return true }
        if state.watchingLiveId != nil { leaveLive(); return true }
        if state.liveStarting { closeLiveStart(); return true }
        if state.activityOpen { closeActivity(); return true }
        if state.editingPostId != nil { cancelEdit(); return true }
        if state.openProduct != nil { closeProduct(); return true }
        if state.viewing != nil { closeMedia(); return true }
        if state.commentsPostId != nil || state.commentsPrismId != nil { closeComments(); return true }
        if state.openPostId != nil { closePost(); return true }
        if state.openChatId != nil { closeChat(); return true }
        if state.personSection != nil && state.openPersonId != nil { closePersonSection(); return true }
        if state.openPersonId != nil { closePerson(); return true }
        if state.groupSettingsOpen { closeGroupSettings(); return true }
        if state.openGroupId != nil { closeGroup(); return true }
        if state.searchOpen { closeSearch(); return true }
        if state.settingsPage != nil { settingsBack(); return true }
        if state.profileSection != nil { closeProfileSection(); return true }
        if state.tab != .feed { selectTab(.feed); return true }
        return false
    }

    // MARK: - Активность

    /// Записать событие в ленту активности. person == nil — несколько человек (голоса).
    func record(_ kind: ActivityKind, _ person: User?, targetId: Int64 = 0, preview: String = "", count: Int = 1) {
        if let person, person.id == state.me.id || state.blocked.contains(person.id) { return }
        let actorName: String
        if let person, Demo.person(person.id) == nil { actorName = person.name } else { actorName = "" }
        let item = ActivityItem(
            id: newId(), kind: kind, actorId: person?.id ?? 0, at: clock(), targetId: targetId,
            preview: String(preview.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80)), count: count,
            actorName: actorName, actorHue: person?.hue ?? 0.5
        )
        state.activity = Activity.add(state.activity, item)
    }

    func openActivity() {
        Telemetry.track(.activityOpened)
        var s = state
        s.activityOpen = true
        s.openPersonId = nil
        s.openGroupId = nil
        s.personSection = nil
        state = s
    }

    /// Закрыли ленту — всё в ней прочитано.
    func closeActivity() {
        var s = state
        s.activityOpen = false
        s.activitySeen = clock()
        state = s
    }

    /// Отметить всё прочитанным, не закрывая.
    func markActivitySeen() {
        state.activitySeen = clock()
    }

    /// Нажатие на событие: туда, о чём оно.
    func openActivityItem(_ g: ActivityGroup) {
        let s = state
        closeActivity()
        switch g.kind {
        case .like, .comment, .reply, .mention, .commentLike, .pollVotes:
            if s.findPost(g.targetId) != nil {
                openComments(g.targetId)
            } else if let actor = g.actors.first {
                openPerson(actor.id)
            }
        case .prismLike, .prismComment:
            selectTab(.prism)
            if s.prisms.contains(where: { $0.id == g.targetId }) { state.prismStartId = g.targetId }
        case .friendRequest:
            openProfileSection(.requests)
        case .friendAccepted:
            if let actor = g.actors.first { openPerson(actor.id) }
        case .groupJoin:
            selectTab(.groups)
            openGroup(Int(g.targetId))
        case .live:
            if s.lives.contains(where: { $0.id == g.targetId && $0.live }) {
                watchLive(g.targetId)
            } else if let actor = g.actors.first {
                openPerson(actor.id)
            }
        case .capsuleOpened:
            openProfileSection(.capsules)
        case .repost, .tagged, .witness, .witnessed, .seriesPart:
            if s.findPost(g.targetId) != nil {
                state.openPostId = g.targetId
            } else if let actor = g.actors.first {
                openPerson(actor.id)
            }
        case .storyReply, .missedCall:
            if let actor = g.actors.first {
                if let chat = s.chats.first(where: { $0.peer.id == actor.id }) {
                    openChat(chat.id)
                } else {
                    openPerson(actor.id)
                }
            }
        }
    }

    /// Демо: друг комментирует вашу запись; иногда — упоминает вас.
    private func demoComment<G: RandomNumberGenerator>(_ post: Post, _ fan: User, using rng: inout G) {
        let me = state.me
        let lines = ["Как красиво!", "Это где?", "Хочу так же", "Сохранила себе", "Вот это да", "Отличный момент"]
        let mention = Int.random(in: 0..<3, using: &rng) == 0
        let text = mention
            ? tf("@%s, помнишь, мы туда собирались?", me.handle)
            : t(lines[Int.random(in: 0..<lines.count, using: &rng)])
        let comment = Comment(id: newId(), author: fan, text: text, createdAt: clock())
        state.posts = state.posts.map { p in
            var p = p
            if p.id == post.id {
                p.comments += 1
                p.commentList.append(comment)
            }
            return p
        }
        record(mention ? .mention : .comment, fan, targetId: post.id, preview: text)
        notify(Nudges.commented(fan, post, text))
    }

    // MARK: - Поиск

    /// Открыть поиск; query — сразу с запросом (нажали на #тег).
    func openSearch(_ query: String = "") {
        var s = state
        s.searchOpen = true
        s.searchQuery = query
        s.activityOpen = false
        s.openPersonId = nil
        s.personSection = nil
        s.openGroupId = nil
        s.groupSettingsOpen = false
        s.commentsPostId = nil
        s.commentsPrismId = nil
        s.openChatId = nil
        if !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            s.searchHistory = Search.remember(s.searchHistory, query)
        }
        state = s
    }

    func closeSearch() {
        var s = state
        s.searchOpen = false
        s.searchQuery = ""
        state = s
    }

    func setSearchQuery(_ query: String) {
        state.searchQuery = String(query.prefix(80))
        var q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.hasPrefix("@") { q.removeFirst() }
        searchServer(q)
    }

    @ObservationIgnored private var searchTask: Task<Void, Never>?

    /// Люди на сервере: через 0,4 с после последней буквы (демо-серверу искать некого).
    private func searchServer(_ q: String) {
        searchTask?.cancel()
        searchTask = nil
        if q.count < 2 || net.demo != nil { return }
        let n = net
        searchTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 400_000_000)
            if Task.isCancelled { return }
            _ = try? await n.api.searchUsers(q)
            if Task.isCancelled { return }
            self?.peopleChanged()
        }
    }

    /// Запрос «состоялся» (нажали на результат или «Найти») — в историю. nil — то, что набрано.
    func commitSearch(_ query: String? = nil) {
        Telemetry.track(.searchUsed)
        state.searchHistory = Search.remember(state.searchHistory, query ?? state.searchQuery)
    }

    func clearSearchHistory() {
        state.searchHistory = []
    }

    /// Нажали на «#тег» в тексте — поиск по тегу.
    func openTag(_ tag: String) {
        Telemetry.track(.tagOpened)
        let clean = tag.hasPrefix("#") ? String(tag.dropFirst()) : tag
        openSearch("#" + clean.lowercased())
    }

    /// Нажали на «@логин» — страница человека; незнакомый логин — поиск по нему.
    func openHandle(_ handle: String) {
        let h = (handle.hasPrefix("@") ? String(handle.dropFirst()) : handle).lowercased()
        if h == state.me.handle.lowercased() {
            state.commentsPostId = nil
            state.commentsPrismId = nil
            selectTab(.profile)
        } else if let person = Demo.people.first(where: { $0.handle.lowercased() == h }) {
            state.commentsPostId = nil
            state.commentsPrismId = nil
            openPerson(person.id)
        } else {
            openSearch("@" + h)
        }
    }

    /// Кого подсказать после «@» в поле ввода.
    func mentionCandidates(_ part: String) -> [User] {
        Search.mentionCandidates(part, state.searchablePeople, friends: state.following)
    }

    // MARK: - Правка записи

    /// Править можно только свою запись — в ленте или в группе.
    func startEdit(_ postId: Int64) {
        guard let post = state.findPost(postId), post.author.id == state.me.id else { return }
        state.editingPostId = postId
    }

    func cancelEdit() {
        state.editingPostId = nil
    }

    /// Сохранить правку: новый текст и оставшиеся вложения (убрать можно,
    /// добавить — новой записью). Пустая запись без вложений, чек-ина и
    /// опроса не сохраняется. Ответ — текст ошибки или nil.
    /// Файлы убранных вложений удаляет экран.
    @discardableResult
    func saveEdit(_ postId: Int64, _ text: String, _ media: [Attachment]) -> String? {
        guard let post = state.findPost(postId) else { return t("Запись не найдена") }
        if post.author.id != state.me.id { return t("Править можно только свои записи") }
        let clean = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(2000))
        // Остаются бывшие вложения — в новом порядке (первое — обложка) и с подписями
        let kept = PostEdit.kept(post.media, media)
        if clean.isEmpty && kept.isEmpty && post.checkIn == nil && post.poll == nil { return t("Запись не может быть пустой") }
        if clean == post.text && kept == post.media {
            cancelEdit()
            return nil
        }
        var edited = post
        edited.text = clean
        edited.media = kept
        edited.editedAt = clock()
        Telemetry.track(.postEdited)
        // На сервере — текст и какие вложения остались (по их номерам)
        if !post.outboxKey.isEmpty {
            // Ещё в очереди — уйдёт уже исправленной
            net.updateQueuedPost(post.outboxKey, edited)
        } else if isServerPost(postId) {
            var body: JSONObject = [:]
            body["text"] = clean
            body["keep"] = kept.map(\.id)
            body["captions"] = Dictionary(uniqueKeysWithValues: kept.map { ($0.id, $0.caption) })
            net.queueCall("PATCH", "/v1/posts/\(postId)", body: body, coalesce: "edit:\(postId)")
            kickNet()
        }
        var s = state
        s.posts = s.posts.map { $0.id == postId ? edited : $0 }
        s.olderFeed = s.olderFeed.map { $0.id == postId ? edited : $0 }
        s.groups = s.groups.map { group in
            guard group.posts.contains(where: { $0.id == postId }) else { return group }
            var g = group
            g.posts = g.posts.map { $0.id == postId ? edited : $0 }
            return g
        }
        s.editingPostId = nil
        state = s
        return nil
    }

    // MARK: - Ссылки

    /// Открыть ссылку Memory: запись, профиль, PRISM, группу или тег. false — такого на телефоне нет.
    @discardableResult
    func openLink(_ target: LinkTarget) -> Bool {
        Telemetry.track(.linkOpened)
        let s = state
        switch target {
        case .postLink(let id):
            guard let post = s.findPost(id), !s.blocked.contains(post.author.id), s.canSee(post.author) else { return false }
            var next = state
            next.openPostId = id
            next.activityOpen = false
            next.searchOpen = false
            next.openChatId = nil
            state = next
            return true
        case .profile(let handle):
            let h = handle.lowercased()
            if h != s.me.handle.lowercased() && !Demo.people.contains(where: { $0.handle.lowercased() == h }) { return false }
            openHandle(h)
            return true
        case .prismLink(let id):
            guard s.prisms.contains(where: { $0.id == id }) else { return false }
            selectTab(.prism)
            state.prismStartId = id
            return true
        case .groupLink(let id):
            guard s.groups.contains(where: { $0.id == id }) else { return false }
            selectTab(.groups)
            openGroup(id)
            return true
        case .tagLink(let tag):
            openTag(tag)
            return true
        }
    }

    func closePost() {
        state.openPostId = nil
    }

    // MARK: - Истории

    func openStoryComposer() {
        state.storyComposer = true
    }

    func closeStoryComposer() {
        state.storyComposer = false
    }

    /// Новая история: фото или видео либо текст на градиенте. closeFriends —
    /// только для «Близких друзей». Ответ — текст ошибки или nil.
    @discardableResult
    func publishStory(_ media: Attachment?, _ text: String, bg: Int, closeFriends: Bool) -> String? {
        let clean = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Stories.maxText))
        if media == nil && clean.isEmpty { return t("Добавьте фото, видео или текст") }
        Telemetry.track(.storyPublished)
        let story = Story(id: newId(), authorId: state.me.id, createdAt: clock(), media: media, text: clean,
                          bg: min(max(bg, 0), Stories.backgrounds.count - 1), closeFriends: closeFriends)
        var s = state
        s.stories.append(story)
        s.storyComposer = false
        state = s
        if serverMode {
            net.queueStory(story)
            kickNet()
        }
        return nil
    }

    /// Открыть истории человека; дальше — по кругу остальных с историями.
    func openStories(_ authorId: Int) {
        let s = state
        let now = clock()
        let circles = s.storyCircles(now)
        let order = (s.myActiveStories(now).isEmpty ? [] : [s.me.id]) + circles.map(\.user.id)
        guard order.contains(authorId) else { return }
        let list = storiesOf(authorId)
        state.storyViewer = StoryViewer(authorIds: order, author: authorId, index: Stories.startIndex(list, state.seenStories))
        if let story = currentStory() { seeStory(story.id) }
    }

    /// Открыть подборку «Актуального».
    func openHighlight(_ highlightId: Int64) {
        guard let h = state.highlights.first(where: { $0.id == highlightId }) else { return }
        if !h.storyIds.contains(where: { state.story($0) != nil }) { return }
        state.storyViewer = StoryViewer(authorIds: [h.ownerId], author: h.ownerId, index: 0, highlightId: highlightId)
    }

    func closeStories() {
        var s = state
        s.storyViewer = nil
        s.storyViewersOf = nil
        state = s
    }

    /// Истории, которые сейчас листаются у этого автора.
    func storiesOf(_ authorId: Int) -> [Story] {
        let s = state
        if let highlightId = s.storyViewer?.highlightId {
            guard let h = s.highlights.first(where: { $0.id == highlightId }) else { return [] }
            return h.storyIds.compactMap { s.story($0) }
        }
        let now = clock()
        if authorId == s.me.id { return s.myActiveStories(now) }
        return s.storyCircles(now).first { $0.user.id == authorId }?.stories ?? []
    }

    func currentStory() -> Story? {
        guard let v = state.storyViewer else { return nil }
        let list = storiesOf(v.author)
        return list.indices.contains(v.index) ? list[v.index] : nil
    }

    /// Следующая история; кончились у автора — к следующему автору; у всех — закрыть.
    func nextStory() {
        guard let v = state.storyViewer else { return }
        let list = storiesOf(v.author)
        if v.index + 1 < list.count {
            var next = v
            next.index = v.index + 1
            state.storyViewer = next
        } else {
            let i = (v.authorIds.firstIndex(of: v.author) ?? -1) + 1
            guard v.authorIds.indices.contains(i), v.highlightId == nil else {
                closeStories()
                return
            }
            let author = v.authorIds[i]
            let nextList = storiesOf(author)
            var next = v
            next.author = author
            next.index = Stories.startIndex(nextList, state.seenStories)
            state.storyViewer = next
        }
        if let story = currentStory() { seeStory(story.id) }
    }

    func previousStory() {
        guard let v = state.storyViewer else { return }
        if v.index > 0 {
            var prev = v
            prev.index = v.index - 1
            state.storyViewer = prev
        } else {
            let i = (v.authorIds.firstIndex(of: v.author) ?? -1) - 1
            if v.authorIds.indices.contains(i) && v.highlightId == nil {
                var prev = v
                prev.author = v.authorIds[i]
                prev.index = 0
                state.storyViewer = prev
            }
        }
    }

    /// История показана: отметить просмотренной (и, если чужая, — что я её видел).
    func seeStory(_ storyId: Int64) {
        let me = state.me.id
        let now = clock()
        let first = !state.seenStories.contains(storyId)
        if let st = state.story(storyId), first, st.authorId != me, isServerPerson(st.authorId) {
            // История с сервера — отметить там (автор увидит в «Кто смотрел»)
            let body: JSONObject = ["liked": false]
            net.queueCall("POST", "/v1/stories/\(storyId)/view", body: body, coalesce: "view:\(storyId)")
            kickNet()
        }
        var s = state
        s.seenStories.insert(storyId)
        s.stories = s.stories.map { $0.id == storyId && $0.authorId != me ? Stories.view($0, me, now) : $0 }
        state = s
    }

    /// Сердечко на чужую историю: автору — «❤️» в переписку с цитатой истории.
    func likeStory(_ storyId: Int64) {
        guard let story = state.story(storyId) else { return }
        let me = state.me.id
        if story.authorId == me || story.views.contains(where: { $0.userId == me && $0.liked }) { return }
        let now = clock()
        state.stories = state.stories.map { $0.id == storyId ? Stories.view($0, me, now, liked: true) : $0 }
        if isServerPerson(story.authorId) {
            let body: JSONObject = ["liked": true]
            net.queueCall("POST", "/v1/stories/\(storyId)/view", body: body, coalesce: "view:\(storyId)")
        }
        replyToStory(storyId, "❤️")
    }

    /// Ответ на историю — сообщением автору, с цитатой истории над ним.
    func replyToStory(_ storyId: Int64, _ text: String) {
        guard let story = state.story(storyId) else { return }
        let clean = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1000))
        if clean.isEmpty || story.authorId == state.me.id { return }
        guard let chatId = chatWith(story.authorId) else { return }
        append(chatId, Message(id: newId(), fromMe: true, text: clean, time: Self.now(), story: Stories.ref(story)))
    }

    /// Переписка с человеком: есть — её номер, нет — создать (не открывая).
    private func chatWith(_ userId: Int) -> Int? {
        guard let person = Demo.person(userId) else { return nil }
        if let existing = state.chats.first(where: { $0.peer.id == userId }) { return existing.id }
        let id = (state.chats.map(\.id).max() ?? 0) + 1
        state.chats.insert(Chat(id: id, peer: person, messages: []), at: 0)
        return id
    }

    /// Удалить свою историю — и из «Актуального». Файл удаляет экран.
    func deleteStory(_ storyId: Int64) {
        let me = state.me.id
        let onServer = serverMode && storyId >= Self.serverIdBase
        if serverStoryIds.contains(storyId) || onServer {
            net.queueCall("DELETE", "/v1/stories/\(storyId)")
            kickNet()
        }
        let before: [Highlight] = state.highlights.filter { $0.ownerId == me }
        var s = state
        s.stories.removeAll { $0.id == storyId && $0.authorId == me }
        s.highlights = s.highlights.map { h -> Highlight in
            guard h.ownerId == me else { return h }
            var x = h
            x.storyIds.removeAll { $0 == storyId }
            if x.coverId == storyId { x.coverId = x.storyIds.first ?? 0 }
            return x
        }.filter { $0.ownerId != me || !$0.storyIds.isEmpty }
        state = s
        let after: [Highlight] = state.highlights.filter { $0.ownerId == me }
        let left = Set(after.map(\.id))
        for h in before where !left.contains(h.id) { deletedHighlights.insert(h.id) }
        if after != before { pushHighlights() }
        guard let v = state.storyViewer else { return }
        let list = storiesOf(v.author)
        if list.isEmpty {
            closeStories()
        } else if v.index >= list.count {
            var next = v
            next.index = list.count - 1
            state.storyViewer = next
        }
    }

    func openStoryViewers(_ storyId: Int64) {
        state.storyViewersOf = storyId
    }

    func closeStoryViewers() {
        state.storyViewersOf = nil
    }

    /// Добавить друга в «Близкие друзья» или убрать.
    func toggleCloseFriend(_ userId: Int) {
        guard state.following.contains(userId) else { return }
        if state.closeFriends.contains(userId) {
            state.closeFriends.remove(userId)
        } else {
            state.closeFriends.insert(userId)
        }
        if serverMode {
            pushCloseFriends()
            kickNet()
        }
    }

    /// Мои истории, которые уже на сервере (номер сервера).
    @ObservationIgnored private var serverStoryIds: Set<Int64> = []

    /// Истории с сервера: чужие заменяют прежние чужие с сервера; у своих —
    /// свежий список «Кто смотрел». Фото и видео чужих — качаются.
    @MainActor func syncStories() async throws {
        let n = net
        let list = try await n.api.stories()
        let me = state.me.id
        var mine: [Int64: Story] = [:]
        for item in list where item.story.authorId == me { mine[item.story.id] = item.story }
        serverStoryIds.formUnion(mine.keys)
        let blocked = state.blocked
        let others = list.filter { $0.story.authorId != me && !blocked.contains($0.story.authorId) }
        let seen: [Int64] = others.filter(\.seen).map(\.story.id)
        var s = state
        // Истории из «Актуального» остаются, даже если старше суток
        let inHighlights: Set<Int64> = Set(s.highlights.flatMap(\.storyIds))
        let fresh: Set<Int64> = Set(others.map(\.story.id))
        let kept: [Story] = s.stories.filter { st in
            if st.authorId == me || !isServerPerson(st.authorId) { return true }
            return inHighlights.contains(st.id) && !fresh.contains(st.id)
        }
        let refreshed: [Story] = kept.map { st -> Story in
            guard let srv = mine[st.id] else { return st }
            var x = st
            x.views = srv.views
            return x
        }
        s.stories = refreshed + others.map(\.story)
        s.seenStories.formUnion(seen)
        state = s
        peopleChanged()
        await fetchStoryMedia(others.map(\.story))
    }

    /// Своё «Актуальное» — на новый телефон: если здесь подборок нет, а
    /// на сервере есть, они и их истории приходят оттуда.
    @MainActor func syncMyHighlights() async throws {
        let n = net
        let serverId = n.session.userId
        if !serverMode || serverId <= 0 { return }
        let hs = try await n.api.highlights(serverId, own: true)
        var s = state
        let me = s.me.id
        let mine = Set(s.highlights.filter { $0.ownerId == me }.map(\.id))
        let known = Set(s.stories.map(\.id))
        let deleted = deletedHighlights
        s.highlights += hs.highlights.filter { !mine.contains($0.id) && !deleted.contains($0.id) }
        s.stories += hs.stories.filter { !known.contains($0.id) }
        state = s
        // Новые свои номера — после пришедших, чтобы не совпали
        if let top = hs.highlights.map(\.id).max() { nextId = max(nextId, top + 1) }
        highlightsPulled = true
        await fetchStoryMedia(hs.stories)
    }

    /// Своё «Актуальное» с сервера уже забрали: теперь можно отправлять своё
    /// (иначе пустой список здесь стёр бы его там).
    @ObservationIgnored private var highlightsPulled = false

    /// «Актуальное» — на сервер (целиком, важно последнее): только истории,
    /// которые уже там; ещё не ушедшие догонят после (adoptServerIds).
    private func pushHighlights() {
        if !serverMode || !net.session.signedIn { return }
        // Сначала — что уже на сервере (иначе пустой список здесь стёр бы его там)
        if !highlightsPulled {
            if !demoReplies { return }
            Task { @MainActor [weak self] in
                guard let self else { return }
                do {
                    try await self.syncMyHighlights()
                } catch {
                    return
                }
                self.pushHighlights()
            }
            return
        }
        let me = state.me.id
        var items: [JSONObject] = []
        for h in state.highlights where h.ownerId == me {
            let ids: [Int64] = h.storyIds.filter { $0 >= Self.serverIdBase }
            if ids.isEmpty { continue }
            var o: JSONObject = [:]
            o["id"] = h.id
            o["title"] = h.title
            o["stories"] = ids
            o["cover"] = h.coverId
            items.append(o)
        }
        let body: JSONObject = ["items": items]
        net.queueCall("PUT", "/v1/me/highlights", body: body, coalesce: "highlights")
        kickNet()
    }

    /// Новая подборка «Актуального» из своих историй. Ответ — её номер или nil.
    @discardableResult
    func createHighlight(_ title: String, _ storyIds: [Int64]) -> Int64? {
        let s = state
        var seen = Set<Int64>()
        let mine = storyIds.filter { id in
            s.stories.contains { $0.id == id && $0.authorId == s.me.id } && seen.insert(id).inserted
        }
        if mine.isEmpty { return nil }
        let clean = String(title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Stories.maxTitle))
        let h = Highlight(id: newId(), ownerId: s.me.id, title: clean.isEmpty ? t("Актуальное") : clean, storyIds: mine)
        state.highlights.append(h)
        pushHighlights()
        return h.id
    }

    func renameHighlight(_ id: Int64, _ title: String) {
        let clean = String(title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Stories.maxTitle))
        updateHighlight(id) { h in
            if !clean.isEmpty { h.title = clean }
        }
    }

    func addToHighlight(_ id: Int64, _ storyId: Int64) {
        updateHighlight(id) { h in
            if !h.storyIds.contains(storyId) { h.storyIds.append(storyId) }
        }
    }

    func removeFromHighlight(_ id: Int64, _ storyId: Int64) {
        updateHighlight(id) { h in
            h.storyIds.removeAll { $0 == storyId }
            if h.coverId == storyId { h.coverId = h.storyIds.first ?? 0 }
        }
    }

    func setHighlightCover(_ id: Int64, _ storyId: Int64) {
        updateHighlight(id) { h in
            if h.storyIds.contains(storyId) { h.coverId = storyId }
        }
    }

    func deleteHighlight(_ id: Int64) {
        let me = state.me.id
        state.highlights.removeAll { $0.id == id && $0.ownerId == me }
        deletedHighlights.insert(id)
        pushHighlights()
    }

    /// Свои подборки, удалённые здесь: с сервера их обратно не забираем.
    @ObservationIgnored private var deletedHighlights = Set<Int64>()

    /// Изменить свою подборку; опустевшая — убирается.
    private func updateHighlight(_ id: Int64, _ change: (inout Highlight) -> Void) {
        let me = state.me.id
        state.highlights = state.highlights.map { h -> Highlight in
            var x = h
            if x.id == id && x.ownerId == me { change(&x) }
            return x
        }.filter { $0.ownerId != me || !$0.storyIds.isEmpty }
        // Опустела и ушла — тоже удалена
        if !state.highlights.contains(where: { $0.id == id && $0.ownerId == me }) { deletedHighlights.insert(id) }
        pushHighlights()
    }

    /// Демо-истории друзей: у кого нет свежей — появляется; у друзей без
    /// «Актуального» — пара подборок из старых историй. Вызывается после входа.
    func ensureDemoStories() {
        var rng = SystemRandomNumberGenerator()
        ensureDemoStories(using: &rng)
    }

    func ensureDemoStories<G: RandomNumberGenerator>(using rng: inout G) {
        let s = state
        let now = clock()
        var added: [Story] = []
        var hs: [Highlight] = []
        for f in Demo.people {
            if !s.stories.contains(where: { $0.authorId == f.id && $0.active(now) }) && Int.random(in: 0..<3, using: &rng) != 0 {
                let count = 1 + Int.random(in: 0..<3, using: &rng)
                for i in 0..<count {
                    let low: Int64 = 600_000          // 10 минут
                    let high: Int64 = 72_000_000      // 20 часов
                    let ago: Int64 = Int64.random(in: low..<high, using: &rng) - Int64(i)
                    let close = Int.random(in: 0..<5, using: &rng) == 0
                    added.append(demoStory(f.id, at: now.addingTimeInterval(-Double(ago) / 1000), close: close, using: &rng))
                }
            }
            if !s.highlights.contains(where: { $0.ownerId == f.id }) {
                let titles = [t("Путешествия"), t("Друзья"), t("Еда")].shuffled(using: &rng)
                let take = 1 + Int.random(in: 0..<2, using: &rng)
                for title in titles.prefix(take) {
                    let size = 2 + Int.random(in: 0..<3, using: &rng)
                    var old: [Story] = []
                    for _ in 0..<size {
                        let days = Int64.random(in: 3..<60, using: &rng)
                        old.append(demoStory(f.id, at: now.addingTimeInterval(-Double(days * Stories.ttlMs) / 1000), using: &rng))
                    }
                    added += old
                    hs.append(Highlight(id: newId(), ownerId: f.id, title: title, storyIds: old.map(\.id)))
                }
            }
        }
        if added.isEmpty && hs.isEmpty { return }
        var next = state
        next.stories += added
        next.highlights += hs
        state = next
    }

    private func demoStory<G: RandomNumberGenerator>(_ authorId: Int, at: Date, close: Bool = false, using rng: inout G) -> Story {
        let withText = Int.random(in: 0..<3, using: &rng) == 0
        let text = withText ? t(Stories.demoTexts[Int.random(in: 0..<Stories.demoTexts.count, using: &rng)]) : ""
        let bg = Int.random(in: 0..<Stories.backgrounds.count, using: &rng)
        let seed = Int.random(in: 0..<1000, using: &rng)
        return Story(id: newId(), authorId: authorId, createdAt: at, text: text, bg: bg, seed: seed, closeFriends: close)
    }

    /// Демо-жизнь историй: друг выкладывает новую, мою историю смотрят
    /// (близкие — «для близких»), иногда отвечают на неё в личку.
    func storyEvent<G: RandomNumberGenerator>(_ friend: User, using rng: inout G) {
        let s = state
        let now = clock()
        let mine = s.myActiveStories(now)
        if !mine.isEmpty && Int.random(in: 0..<3, using: &rng) != 0 {
            let story = mine[Int.random(in: 0..<mine.count, using: &rng)]
            if story.closeFriends && !s.closeFriends.contains(friend.id) { return }
            let liked = Int.random(in: 0..<4, using: &rng) == 0
            state.stories = state.stories.map { $0.id == story.id ? Stories.view($0, friend.id, now, liked: liked) : $0 }
            if Int.random(in: 0..<5, using: &rng) == 0 {
                let lines = ["Красота!", "Где это?", "Хочу туда же", "😍"]
                let text = t(lines[Int.random(in: 0..<lines.count, using: &rng)])
                guard let chatId = chatWith(friend.id) else { return }
                append(chatId, Message(id: newId(), fromMe: false, text: text, time: Self.now(), story: Stories.ref(story)))
                record(.storyReply, friend, targetId: story.id, preview: text)
                if state.openChatId != chatId { notify(Nudges.message(friend, text, chatId: chatId)) }
            }
        } else if !s.stories.contains(where: { $0.authorId == friend.id && $0.active(now) }) {
            let close = Int.random(in: 0..<5, using: &rng) == 0
            let story = demoStory(friend.id, at: now, close: close, using: &rng)
            state.stories.append(story)
        }
        // Чужие истории старше суток, не попавшие в «Актуальное», больше не нужны
        pruneStories(now)
    }

    /// Убрать чужие истории, которые истекли и не лежат в «Актуальном».
    func pruneStories(_ now: Date? = nil) {
        let moment = now ?? clock()
        let me = state.me.id
        let kept = Set(state.highlights.flatMap(\.storyIds))
        let stories = state.stories.filter { $0.authorId == me || $0.active(moment) || kept.contains($0.id) }
        if stories.count == state.stories.count { return }
        var s = state
        s.stories = stories
        s.seenStories = s.seenStories.intersection(stories.map(\.id))
        state = s
    }

    // MARK: - Репосты

    /// Копия записи для репоста или сообщения; у репоста без слов — сам оригинал.
    func postRef(_ post: Post) -> PostRef {
        if let root = post.repostOf, post.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, post.media.isEmpty {
            return root
        }
        return PostRef(
            postId: post.id, authorId: post.author.id, authorName: post.author.name, text: String(post.text.prefix(500)),
            photo: post.media.first(where: { $0.kind == .photo && !$0.sticker })?.fileName ?? "",
            seed: post.artSeed ?? 0, createdAt: post.createdAt
        )
    }

    func openRepost(_ postId: Int64) {
        var s = state
        s.repostingPostId = postId
        s.sharingPostId = nil
        state = s
    }

    func openSendToChat(_ postId: Int64) {
        var s = state
        s.sharingPostId = postId
        s.repostingPostId = nil
        s.sharingStoryId = nil
        s.sharingPrismId = nil
        state = s
    }

    /// «Отправить» у истории: в «Личное» или (свою) — в переписку.
    func openShareStory(_ storyId: Int64) {
        var s = state
        s.sharingStoryId = storyId
        s.sharingPostId = nil
        s.repostingPostId = nil
        s.sharingPrismId = nil
        state = s
    }

    /// «Отправить» у PRISM.
    func openSharePrism(_ prismId: Int64) {
        var s = state
        s.sharingPrismId = prismId
        s.sharingPostId = nil
        s.repostingPostId = nil
        s.sharingStoryId = nil
        state = s
    }

    func closeRepost() {
        var s = state
        s.repostingPostId = nil
        s.sharingPostId = nil
        s.sharingStoryId = nil
        s.sharingPrismId = nil
        state = s
    }

    // MARK: Целиком: запись, история, PRISM — в переписку или «Личное»

    /// Запись целиком: текст, все фото и видео, чек-ин, опрос, место; репост без своих слов — карточкой оригинала.
    private func postMessage(_ post: Post) -> Message {
        let blank = post.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let bare = blank && post.media.isEmpty && post.checkIn == nil && post.poll == nil
        if bare, let ref = post.repostOf {
            return Message(id: newId(), fromMe: true, text: "", time: Self.now(), post: ref)
        }
        var sh = SharedFrom(kind: SharedFrom.post, sourceId: post.id, authorId: post.author.id, authorName: post.author.name)
        sh.authorHandle = post.author.handle
        sh.createdAt = Json.ms(post.createdAt)
        sh.checkIn = post.checkIn
        sh.seed = post.artSeed ?? 0
        var m = Message(id: newId(), fromMe: true, text: post.text, time: Self.now(), attachments: post.media,
                        poll: post.poll, place: post.place)
        m.post = post.repostOf
        m.shared = sh
        return m
    }

    private func storyMessage(_ story: Story) -> Message {
        let me = state.me
        let author: User? = story.authorId == me.id ? me : Demo.person(story.authorId)
        var sh = SharedFrom(kind: SharedFrom.story, sourceId: story.id, authorId: story.authorId, authorName: author?.name ?? "")
        sh.authorHandle = author?.handle ?? ""
        sh.createdAt = Json.ms(story.createdAt)
        sh.bg = story.media == nil ? story.bg : -1
        sh.seed = story.seed
        let files: [Attachment] = story.media.map { [$0] } ?? []
        var m = Message(id: newId(), fromMe: true, text: story.text, time: Self.now(), attachments: files)
        m.shared = sh
        return m
    }

    private func prismMessage(_ p: Prism) -> Message {
        var sh = SharedFrom(kind: SharedFrom.prism, sourceId: p.id, authorId: p.author.id, authorName: p.author.name)
        sh.authorHandle = p.author.handle
        sh.createdAt = Json.ms(p.createdAt)
        sh.music = p.music
        sh.seed = p.seed
        let files: [Attachment] = p.video.map { [$0] } ?? []
        var m = Message(id: newId(), fromMe: true, text: p.caption, time: Self.now(), attachments: files)
        m.shared = sh
        return m
    }

    /// Можно ли отправить другим (не только себе в «Личное»): закрытый профиль и
    /// чужие истории — только себе (их видят лишь те, кого выбрал автор).
    func canShareToOthers(_ kind: String, _ authorId: Int, closed: Bool) -> Bool {
        if authorId == state.me.id { return true }
        return kind != SharedFrom.story && !closed
    }

    /// Отправить целиком: файлы с сервера сначала скачиваются — уходит копия от
    /// вашего имени (останется, даже если автор удалит оригинал). text — свои
    /// слова, отдельным сообщением перед ним.
    private func deliverShared(_ chatId: Int, _ m: Message, _ text: String) {
        // Секретная переписка: на сервер уходят только конверт и зашифрованные файлы —
        // чьё это, опрос и место переезжают в текст (он шифруется), открытых полей нет
        let secret = state.chats.first { $0.id == chatId }?.secret == true
        let body: Message = secret ? Self.sealedShape(m) : m
        if body.attachments.isEmpty {
            sendShared(chatId, body, [], text)
            return
        }
        // Копия — своими файлами: удалят оригинал или очистят кэш — в сообщении всё останется
        let n = net
        Task { @MainActor [weak self] in
            var copies: [Attachment] = []
            for a in body.attachments {
                let src: URL?
                if n.isRemote(a.fileName) {
                    src = try? await n.fetchMedia(a.fileName, ext: AppModel.mediaExt(a))
                } else {
                    src = MediaFiles.url(a)
                }
                var copy: Attachment? = nil
                if let src {
                    copy = await Task.detached(priority: .userInitiated) { AppModel.copyForShare(a, src) }.value
                }
                guard let copy else {
                    self?.state.notice = t("Не удалось скачать фото или видео — проверьте сеть")
                    return
                }
                copies.append(copy)
            }
            self?.sendShared(chatId, body, copies, text)
        }
    }

    /// Для секретной переписки: всё открытое — в текст (чьё, чек-ин, опрос, место, репост).
    private static func sealedShape(_ m: Message) -> Message {
        var lines: [String] = []
        if let sh = m.shared {
            let name = sh.authorName.trimmingCharacters(in: .whitespaces)
            let who: String = name.isEmpty ? "@" + sh.authorHandle : name
            lines.append(who + " · " + sharedKind(sh.kind))
            if let c = sh.checkIn {
                let parts: [String] = [c.emoji, c.title, c.subject].filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
                lines.append(parts.joined(separator: " "))
            }
        }
        if !m.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { lines.append(m.text) }
        if let p = m.poll {
            let options: [String] = p.options.map { "• " + $0.text }
            lines.append(([p.question] + options).joined(separator: "\n"))
        }
        if let place = m.place { lines.append("📍 " + place.title) }
        if let r = m.post { lines.append(r.authorName + ": " + r.text) }
        var x = m
        x.text = lines.joined(separator: "\n\n")
        x.shared = nil
        x.poll = nil
        x.place = nil
        x.post = nil
        return x
    }

    private static func sharedKind(_ kind: String) -> String {
        if kind == SharedFrom.story { return t("История§story") }
        if kind == SharedFrom.prism { return "PRISM" }
        return t("Запись")
    }

    /// Своя копия файла — с новым номером в папке вложений; nil — файла нет или не скопировался.
    private static func copyForShare(_ a: Attachment, _ src: URL) -> Attachment? {
        let fm = FileManager.default
        guard fm.fileExists(atPath: src.path) else { return nil }
        let id = UUID().uuidString
        var ext = src.pathExtension
        if ext.isEmpty { ext = String(mediaExt(a).drop(while: { $0 == "." })) }
        if ext.isEmpty { ext = "bin" }
        let name = id + "." + ext
        let target = MediaFiles.directory.appendingPathComponent(name)
        do {
            try fm.copyItem(at: src, to: target)
        } catch {
            return nil
        }
        let attrs = try? fm.attributesOfItem(atPath: target.path)
        var x = Attachment(id: id, kind: a.kind, fileName: name, name: a.name)
        x.size = (attrs?[.size] as? NSNumber)?.int64Value ?? a.size
        x.voiceFlag = a.voiceFlag
        x.durationMs = a.durationMs
        x.waveform = a.waveform
        x.stickerFlag = a.stickerFlag
        x.animationId = a.animationId
        x.frameFiles = a.frameFiles
        x.frameRate = a.frameRate
        x.tags = a.tags
        return x
    }

    private func sendShared(_ chatId: Int, _ m: Message, _ attachments: [Attachment], _ text: String) {
        let words = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1000))
        if !words.isEmpty { send(chatId, words) }
        send(chatId, m.text, attachments: attachments, place: m.place, shared: m.shared, pollCopy: m.poll, postRef: m.post)
        state.notice = chatId == personalChatId ? t("Сохранено в «Личное»") : t("Отправлено")
    }

    func sendStoryToChat(_ storyId: Int64, _ chatId: Int, _ text: String = "") {
        guard let story = state.story(storyId) else { return }
        if chatId != personalChatId && !canShareToOthers(SharedFrom.story, story.authorId, closed: false) { return }
        if chatId == personalChatId { ensurePersonal() }
        deliverShared(chatId, storyMessage(story), text)
        state.sharingStoryId = nil
    }

    func sendPrismToChat(_ prismId: Int64, _ chatId: Int, _ text: String = "") {
        guard let p = state.prisms.first(where: { $0.id == prismId }) else { return }
        if chatId != personalChatId && !canShareToOthers(SharedFrom.prism, p.author.id, closed: p.author.closed) { return }
        if chatId == personalChatId { ensurePersonal() }
        deliverShared(chatId, prismMessage(p), text)
        state.sharingPrismId = nil
    }

    /// Нажали на шапку целиком отправленного: открыть оригинал, если он есть на телефоне.
    func openShared(_ sh: SharedFrom) {
        var opened = false
        if sh.kind == SharedFrom.post { opened = openLink(.postLink(sh.sourceId)) }
        if sh.kind == SharedFrom.prism { opened = openLink(.prismLink(sh.sourceId)) }
        if !opened { state.notice = t("Оригинала уже нет — копия осталась здесь") }
    }

    /// Репост в свою ленту: оригинал карточкой, comment — свои слова (может
    /// быть пустым). Закрытые профили и свои записи без слов не репостятся.
    /// Ответ — текст ошибки или nil.
    @discardableResult
    func repost(_ postId: Int64, _ comment: String = "") -> String? {
        let s = state
        guard let post = s.findPost(postId) else { return t("Запись не найдена") }
        if post.author.closed && post.author.id != s.me.id { return t("Записями закрытого профиля нельзя поделиться") }
        let ref = postRef(post)
        let clean = comment.trimmingCharacters(in: .whitespacesAndNewlines)
        if ref.authorId == s.me.id && clean.isEmpty { return t("Добавьте пару слов к своей записи") }
        Telemetry.track(.reposted)
        let mine = Post(id: newId(), author: s.me, text: String(clean.prefix(2000)), minutesAgo: 0, createdAt: clock(), repostOf: ref)
        func bump(_ p: Post) -> Post {
            guard p.id == ref.postId else { return p }
            var x = p
            x.reposts += 1
            return x
        }
        var next = state
        next.posts = [mine] + next.posts.map(bump)
        next.groups = next.groups.map { g in
            var x = g
            x.posts = g.posts.map(bump)
            return x
        }
        next.repostingPostId = nil
        state = next
        return nil
    }

    /// Отправить запись в переписку — карточкой, со своими словами.
    func sendPostToChat(_ postId: Int64, _ chatId: Int, _ text: String = "") {
        guard let post = state.findPost(postId) else { return }
        if chatId != personalChatId && !canShareToOthers(SharedFrom.post, post.author.id, closed: post.author.closed) { return }
        Telemetry.track(.linkShared)
        if chatId == personalChatId { ensurePersonal() }
        deliverShared(chatId, postMessage(post), text)
        state.sharingPostId = nil
    }

    /// Нажали на запись внутри репоста или сообщения. false — её нет на этом телефоне.
    @discardableResult
    func openPostRef(_ ref: PostRef) -> Bool { openLink(.postLink(ref.postId)) }

    // MARK: - Отметки на фото

    /// Записи, где меня отметили на фото (у себя на телефоне — в своих и друзей).
    var taggedPosts: [Post] { state.taggedPosts }

    /// Убрать отметку с собой на чужом фото (с сервером — запрос автору записи не нужен).
    func untagMe(_ postId: Int64) {
        let me = state.me.id
        updatePosts(postId) { p in
            p.media = p.media.map { a in
                var x = a
                x.tags.removeAll { $0.userId == me }
                return x
            }
        }
    }

    // MARK: - Звонки

    /// Связь звонков: демо, пока нет сервера.
    @ObservationIgnored var callTransport: CallTransport = DemoCallTransport.shared
    @ObservationIgnored private var callTask: Task<Void, Never>?
    /// Приложение на экране: тогда входящий звонок и так во весь экран, а
    /// свёрнутому — уведомлением. Задаёт MemoryApp; без него — «свёрнуто».
    @ObservationIgnored var isForeground: () -> Bool = { false }

    /// Позвонить. Ответ — текст ошибки или nil.
    @discardableResult
    func startCall(_ peerId: Int, video: Bool) -> String? {
        let s = state
        if s.call != nil { return t("Звонок уже идёт") }
        if s.blocked.contains(peerId) { return t("Вы заблокировали этого человека") }
        guard Demo.person(peerId) != nil else { return t("Не удалось позвонить") }
        Telemetry.track(video ? .videoCall : .voiceCall)
        let call = ActiveCall(id: newId(), peerId: peerId, video: video, outgoing: true, phase: .calling,
                              startedAt: clock(), cameraOn: video)
        callTransport.connect(room: call.room, token: "", video: video)
        state.call = call
        if demoReplies {
            callTask?.cancel()
            // Демо: чаще всего друг отвечает через пару секунд, иногда — нет
            let noAnswer = Int.random(in: 0..<8) == 0
            let delay: UInt64 = noAnswer ? 12_000_000_000 : UInt64.random(in: 2_000_000_000..<5_000_000_000)
            callTask = Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: delay)
                guard !Task.isCancelled, let self else { return }
                if noAnswer { self.callTimeout() } else { self.callAnswered() }
            }
        }
        return nil
    }

    /// Собеседник ответил — разговор пошёл.
    func callAnswered() {
        guard var c = state.call, c.phase == .calling else { return }
        c.phase = .active
        c.connectedAt = clock()
        state.call = c
    }

    /// Звонят мне (демо — друг; с сервером — пуш). Ничего не делает, если звонки от него запрещены.
    func incomingCall(_ peerId: Int, video: Bool) {
        let s = state
        if s.call != nil || !Calls.allowed(peerId, friends: s.following, blocked: s.blocked, who: s.privacy.calls) { return }
        guard let person = Demo.person(peerId) else { return }
        let call = ActiveCall(id: newId(), peerId: peerId, video: video, outgoing: false, phase: .incoming,
                              startedAt: clock(), cameraOn: video)
        state.call = call
        if demoReplies {
            callTask?.cancel()
            callTask = Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: UInt64(Calls.ringMs) * 1_000_000)
                guard !Task.isCancelled, let self else { return }
                self.callTimeout()
            }
        }
        // Приложение открыто — звонок и так на весь экран; свёрнуто — уведомлением
        if !isForeground() { notify(Nudges.incomingCall(person, video: video)) }
    }

    /// Принять входящий.
    func acceptCall() {
        guard var c = state.call, c.phase == .incoming else { return }
        callTask?.cancel()
        callTask = nil
        callTransport.connect(room: c.room, token: "", video: c.video)
        c.phase = .active
        c.connectedAt = clock()
        state.call = c
    }

    /// Отклонить входящий.
    func declineCall() {
        guard let c = state.call, c.phase == .incoming else { return }
        finishCall(Calls.record(c, clock(), declined: true))
    }

    /// Положить трубку / отменить исходящий.
    func endCall() {
        guard let c = state.call else { return }
        finishCall(Calls.record(c, clock()))
    }

    /// Никто не ответил: исходящий — «нет ответа», входящий — пропущенный.
    func callTimeout() {
        guard let c = state.call, c.phase != .active else { return }
        finishCall(Calls.record(c, clock()))
        if !c.outgoing, let person = Demo.person(c.peerId) {
            record(.missedCall, person, targetId: c.id)
            notify(Nudges.missedCall(person, video: c.video, chatId: chatWith(c.peerId) ?? 0))
        }
    }

    private func finishCall(_ entry: CallRecord) {
        callTask?.cancel()
        callTask = nil
        callTransport.hangUp()
        let chatId = chatWith(entry.peerId)
        var s = state
        s.call = nil
        s.callLog = Calls.add(s.callLog, entry)
        state = s
        // Строка звонка — в переписке с человеком
        if let chatId {
            append(chatId, Message(id: newId(), fromMe: entry.outgoing, text: "", time: Self.now(), call: entry))
        }
    }

    func toggleMute() {
        updateCall { c in
            c.muted.toggle()
            callTransport.setMuted(c.muted)
        }
    }

    func toggleCamera() {
        updateCall { c in
            c.cameraOn.toggle()
            callTransport.setCamera(on: c.cameraOn, front: c.frontCamera)
        }
    }

    func flipCamera() {
        updateCall { c in
            c.frontCamera.toggle()
            callTransport.setCamera(on: c.cameraOn, front: c.frontCamera)
        }
    }

    func toggleSpeaker() {
        updateCall { $0.speaker.toggle() }
    }

    private func updateCall(_ change: (inout ActiveCall) -> Void) {
        guard var c = state.call else { return }
        change(&c)
        state.call = c
    }

    /// Перезвонить из истории звонков или переписки. Ответ — текст ошибки или nil.
    @discardableResult
    func callBack(_ entry: CallRecord) -> String? { startCall(entry.peerId, video: entry.video) }

    func clearCallLog() {
        state.callLog = []
    }

    // MARK: - Эфиры

    /// Видеосвязь эфиров: демо, пока нет сервера LiveKit.
    @ObservationIgnored var liveTransport: LiveTransport = DemoLiveTransport.shared
    @ObservationIgnored private var liveTask: Task<Void, Never>?

    func openLiveStart() {
        state.liveStarting = true
    }

    func closeLiveStart() {
        state.liveStarting = false
    }

    /// Начать свой эфир. Ответ — текст ошибки или nil.
    @discardableResult
    func startLive(_ title: String, friendsOnly: Bool) -> String? {
        if state.myLive != nil { return t("Эфир уже идёт") }
        let clean = String(title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Lives.maxTitle))
        if clean.isEmpty { return t("Назовите эфир — так друзья поймут, о чём он") }
        let live = LiveStream(id: newId(), hostId: state.me.id, title: clean, startedAt: clock(),
                              friendsOnly: friendsOnly, seed: Int.random(in: 0..<1000))
        Telemetry.track(.liveStarted)
        liveTransport.publish(room: live.room, token: "")
        var s = state
        s.myLive = live
        s.watchingLiveId = live.id
        s.liveStarting = false
        s.liveSummary = nil
        state = s
        ensureLiveTicker()
        return nil
    }

    /// Закончить свой эфир — итог на экране.
    func endLive() {
        guard var live = state.myLive else { return }
        liveTransport.leave()
        live.endedAt = clock()
        live.viewers = 0
        var s = state
        s.myLive = nil
        s.watchingLiveId = nil
        s.liveSummary = live
        s.confirmEndLive = false
        state = s
    }

    /// Вернуться на экран своего идущего эфира.
    func returnToMyLive() {
        guard let live = state.myLive else { return }
        state.watchingLiveId = live.id
    }

    func cancelEndLive() {
        state.confirmEndLive = false
    }

    func dismissLiveSummary() {
        state.liveSummary = nil
    }

    /// Смотреть эфир друга.
    func watchLive(_ liveId: Int64) {
        guard let live = state.visibleLives.first(where: { $0.id == liveId }) else { return }
        Telemetry.track(.liveWatched)
        liveTransport.join(room: live.room, token: "")
        var s = state
        s.watchingLiveId = liveId
        s.activityOpen = false
        s.searchOpen = false
        s.lives = s.lives.map { $0.id == liveId ? Lives.viewers($0, 1) : $0 }
        state = s
        ensureLiveTicker()
    }

    /// Выйти из эфира друга.
    func leaveLive() {
        guard let id = state.watchingLiveId else { return }
        if state.myLive?.id == id { return }
        liveTransport.leave()
        var s = state
        s.watchingLiveId = nil
        s.lives = s.lives.map { $0.id == id ? Lives.viewers($0, -1) : $0 }
        state = s
    }

    private func updateLive(_ id: Int64, _ change: (LiveStream) -> LiveStream) {
        var s = state
        if let mine = s.myLive, mine.id == id { s.myLive = change(mine) }
        s.lives = s.lives.map { $0.id == id ? change($0) : $0 }
        state = s
    }

    /// Комментарий в открытом эфире.
    func sendLiveComment(_ text: String) {
        guard let id = state.watchingLiveId else { return }
        let clean = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Lives.maxComment))
        if clean.isEmpty { return }
        let me = state.me
        let comment = LiveComment(id: newId(), authorId: me.id, name: me.name, text: clean, at: clock(), hue: me.hue)
        updateLive(id) { Lives.addComment($0, comment) }
    }

    /// Сердечко в открытом эфире.
    func sendHeart() {
        guard let id = state.watchingLiveId else { return }
        updateLive(id) { live in
            var x = live
            x.hearts += 1
            return x
        }
    }

    /// Друг начал эфир: в «Историях», в ленте активности и уведомлением.
    func friendGoesLive<G: RandomNumberGenerator>(_ friend: User, using rng: inout G) {
        if state.blocked.contains(friend.id) || state.lives.contains(where: { $0.hostId == friend.id && $0.live }) { return }
        let title = Lives.demoTitle(Int.random(in: 0..<100, using: &rng))
        let live = LiveStream(id: newId(), hostId: friend.id, title: title, startedAt: clock(),
                              viewers: 3 + Int.random(in: 0..<20, using: &rng), seed: Int.random(in: 0..<1000, using: &rng))
        state.lives = [Lives.viewers(live, 0)] + state.lives
        record(.live, friend, targetId: live.id, preview: title)
        notify(Nudges.liveStarted(friend, title))
        ensureLiveTicker()
    }

    /// Шаг демо-эфиров: в свой эфир приходят зрители, сердечки и
    /// комментарии; эфиры друзей живут и через несколько минут кончаются.
    func liveTick<G: RandomNumberGenerator>(using rng: inout G) {
        let now = clock()
        var s = state
        let people = Demo.people.filter { !s.blocked.contains($0.id) }
        var mine = s.myLive
        if var m = mine {
            m = Lives.viewers(m, Int.random(in: -1..<4, using: &rng))
            m.hearts += Int.random(in: 0..<6, using: &rng)
            if !people.isEmpty && Int.random(in: 0..<3, using: &rng) == 0 {
                let p = people[Int.random(in: 0..<people.count, using: &rng)]
                let text = Lives.demoComment(Int.random(in: 0..<100, using: &rng))
                m = Lives.addComment(m, LiveComment(id: newId(), authorId: p.id, name: p.name, text: text, at: now, hue: p.hue))
            }
            mine = m
        }
        var lives: [LiveStream] = []
        for l in s.lives where l.live {
            // Эфир друга идёт 3–10 минут; смотрите — не кончится, пока вы в нём
            if s.watchingLiveId != l.id && now.timeIntervalSince(l.startedAt) > 3 * 60 && Int.random(in: 0..<8, using: &rng) == 0 {
                continue
            }
            var x = Lives.viewers(l, Int.random(in: -2..<3, using: &rng))
            x.hearts = l.hearts + Int.random(in: 0..<4, using: &rng)
            if !people.isEmpty && Int.random(in: 0..<2, using: &rng) == 0 {
                let p = people[Int.random(in: 0..<people.count, using: &rng)]
                if p.id != l.hostId {
                    let text = Lives.demoComment(Int.random(in: 0..<100, using: &rng))
                    x = Lives.addComment(x, LiveComment(id: newId(), authorId: p.id, name: p.name, text: text, at: now, hue: p.hue))
                }
            }
            lives.append(x)
        }
        s.myLive = mine
        s.lives = lives
        if let id = s.watchingLiveId {
            let stillThere = mine?.id == id || lives.contains(where: { $0.id == id })
            if !stillThere { s.watchingLiveId = nil }
        }
        state = s
    }

    /// Демо-эфиры живут сами, пока идёт хоть один. В тестах (без демо-ответов) — только liveTick вручную.
    private func ensureLiveTicker() {
        guard demoReplies, liveTask == nil else { return }
        liveTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                if self.state.myLive == nil && self.state.lives.isEmpty {
                    self.liveTask = nil
                    return
                }
                try? await Task.sleep(nanoseconds: UInt64.random(in: 1_500_000_000...3_000_000_000))
                if Task.isCancelled { return }
                var rng = SystemRandomNumberGenerator()
                self.liveTick(using: &rng)
            }
        }
    }

    // MARK: - Секретная и исчезающая переписка

    /// Хранилище своего ключа шифрования (SecureStore); без него — в памяти, для тестов.
    @ObservationIgnored private var keyStore: KeyValueStore?
    @ObservationIgnored private var memoryKey: ChatKeyPair?

    /// Последний конверт, который ушёл бы на сервер, — для проверки, что текста в нём нет.
    @ObservationIgnored private(set) var lastEnvelope: String?

    /// Ключи файлов последнего секретного сообщения (attachmentId → FileKey.encoded) — для проверки.
    @ObservationIgnored private(set) var lastFileKeys: [String: String] = [:]

    func attachKeys(_ store: KeyValueStore) {
        keyStore = store
    }

    /// Свой ключ: открытый показывается в коде безопасности, закрытый не покидает телефон.
    func myKeys() -> ChatKeyPair {
        if let store = keyStore { return ChatKeys(store).identity(state.me.handle) }
        if let key = memoryKey { return key }
        let key = ChatKeyPair.generate()
        memoryKey = key
        return key
    }

    /// Открытый ключ собеседника: с сервера (Directory), у демо-людей — демо-ключ.
    /// nil — человек с сервера без ключа: шифровать нечем (демо-ключ здесь был бы ошибкой).
    private func peerPublic(_ chat: Chat) -> [UInt8]? {
        if let key = Directory.key(chat.peer.id) { return key }
        if isServerPerson(chat.peer.id) { return nil }
        return ChatCrypto.demoPeer(chat.peer.id).publicKey
    }

    /// Ключ переписки (X25519 + HKDF): у обоих телефонов выходит один и тот же.
    private func chatKey(_ chat: Chat) -> [UInt8]? {
        guard let peer = peerPublic(chat) else { return nil }
        return try? ChatCrypto.sessionKey(myKeys(), peer)
    }

    private func aad(_ chat: Chat) -> String {
        "memory-chat:" + [state.me.handle, chat.peer.handle].sorted().joined(separator: "|")
    }

    private func sealFor(_ chat: Chat, _ text: String) -> String? {
        guard let key = chatKey(chat) else { return nil }
        return try? ChatCrypto.seal(key, text, aad: aad(chat))
    }

    /// Проверка конверта перед отправкой: демо-собеседник открывает его своим
    /// ключом; настоящий — тем же ключом переписки, что и у нас (X25519 симметричен).
    private func peerOpen(_ chat: Chat, _ envelope: String) -> String? {
        if Directory.key(chat.peer.id) != nil {
            guard let key = chatKey(chat) else { return nil }
            return ChatCrypto.open(key, envelope, aad: aad(chat))
        }
        guard let key = try? ChatCrypto.sessionKey(ChatCrypto.demoPeer(chat.peer.id), myKeys().publicKey) else { return nil }
        return ChatCrypto.open(key, envelope, aad: aad(chat))
    }

    /// Пришедшее сообщение: конверт секретной переписки — открыть (тогда и
    /// переписка становится секретной: собеседник её включил); ключи файлов
    /// в именах вложений — тоже.
    private func openIncoming(_ chatId: Int, _ m: Message) -> Message {
        guard let chat = state.chats.first(where: { $0.id == chatId }) else { return m }
        if chat.isGroup || Directory.key(chat.peer.id) == nil { return m }
        guard let key = chatKey(chat) else { return m }
        let text: String? = m.text.isEmpty ? "" : ChatCrypto.open(key, m.text, aad: aad(chat))
        let sealedFiles = m.attachments.contains { $0.name.hasPrefix(FileCrypto.sealed) }
        if text == nil && !sealedFiles { return m }
        if !chat.secret { updateChat(chatId) { $0.secret = true } }
        var out = m
        out.text = text ?? m.text
        return out
    }

    /// Чужие фото и видео сообщения — скачать (секретные — расшифровать) и показать.
    private func fetchMessageMedia(_ chatId: Int, _ m: Message) {
        let n = net
        let remote: [Attachment] = m.attachments.filter { n.isRemote($0.fileName) }
        if remote.isEmpty { return }
        guard let chat = state.chats.first(where: { $0.id == chatId }) else { return }
        let key: [UInt8]? = chatKey(chat)
        let ad = aad(chat)
        Task { @MainActor [weak self] in
            for a in remote {
                let isSealed = a.name.hasPrefix(FileCrypto.sealed)
                var fileKey: FileKey? = nil
                if isSealed {
                    let env = String(a.name.dropFirst(FileCrypto.sealed.count))
                    let opened: String? = key.flatMap { ChatCrypto.open($0, env, aad: ad) }
                    fileKey = opened.flatMap { FileKey.decode($0) }
                    if fileKey == nil { continue }
                }
                let ext = AppModel.mediaExt(a)
                guard let file = try? await n.fetchMedia(a.fileName, key: fileKey, ext: ext) else { continue }
                self?.updateMessage(chatId, m.id) { msg in
                    msg.attachments = msg.attachments.map { (x: Attachment) -> Attachment in
                        guard x.id == a.id else { return x }
                        var y = x
                        y.fileName = n.mediaRef(file)
                        if isSealed { y.name = "" }
                        return y
                    }
                }
            }
        }
    }

    /// Расширение скачанного файла: фото — .jpg, видео — .mp4, документ — как в имени.
    private static func mediaExt(_ a: Attachment) -> String {
        switch a.kind {
        case .photo: return ".jpg"
        case .video: return ".mp4"
        default:
            let ext = (a.name as NSString).pathExtension
            if ext.isEmpty || ext.count > 5 { return "" }
            return "." + ext
        }
    }

    /// Человек с настоящего сервера (а не из демо).
    private func isServerPerson(_ userId: Int) -> Bool {
        Directory.get(userId) != nil && !Demo.people.contains { $0.id == userId }
    }

    /// Справочник людей сменился — экранам перерисоваться.
    private func peopleChanged() {
        let v = Directory.version
        if state.peopleVersion != v { state.peopleVersion = v }
    }

    /// Включить или выключить сквозное шифрование переписки. Выключили — отметка о сверке снимается.
    func setSecret(_ chatId: Int, _ on: Bool) {
        // Группы — без сквозного шифрования (ключи на каждого участника — следующий шаг)
        guard let chat = state.chats.first(where: { $0.id == chatId }) else { return }
        if chat.isGroup { return }
        // Человек с сервера ещё не прислал ключ (старая версия приложения) — шифровать нечем
        if on && isServerPerson(chat.peer.id) && Directory.key(chat.peer.id) == nil {
            state.notice = t("У собеседника пока нет ключа шифрования")
            return
        }
        if on { Telemetry.track(.secretChat) }
        updateChat(chatId) { c in
            c.secret = on
            if !on { c.verified = false }
        }
    }

    /// Код безопасности переписки — 12 групп по 5 цифр.
    func safetyNumber(_ chatId: Int) -> String? {
        guard let chat = state.chats.first(where: { $0.id == chatId }) else { return nil }
        guard let peer = peerPublic(chat) else { return nil }
        return ChatCrypto.safetyNumber(myKeys().publicKey, peer)
    }

    /// Человек сверил код с собеседником — отметка «проверено».
    func markVerified(_ chatId: Int, _ verified: Bool = true) {
        updateChat(chatId) { $0.verified = verified }
    }

    /// Исчезающие сообщения: новые исчезнут через ttl. Уже отправленные не меняются.
    func setDisappearing(_ chatId: Int, _ ttl: Disappear) {
        if ttl != .off { Telemetry.track(.disappearing) }
        updateChat(chatId) { $0.disappearMs = ttl.ms }
    }

    /// Убрать исчезнувшие сообщения. Ответ — их вложения (файлы удаляет
    /// вызывающий: модель о файлах не знает).
    @discardableResult
    func sweepExpired(now: Date? = nil) -> [Attachment] {
        let moment = now ?? clock()
        func expired(_ m: Message) -> Bool {
            guard let at = m.expiresAt else { return false }
            return at <= moment
        }
        guard state.chats.contains(where: { c in c.messages.contains(where: expired) }) else { return [] }
        var gone: [Attachment] = []
        state.chats = state.chats.map { chat in
            let dead = chat.messages.filter(expired)
            if dead.isEmpty { return chat }
            var c = chat
            for m in dead { gone += m.attachments }
            c.messages = chat.messages.filter { !expired($0) }
            if let pinned = c.pinnedId, !c.messages.contains(where: { $0.id == pinned }) { c.pinnedId = nil }
            return c
        }
        return gone
    }

    // MARK: - Лента

    /// «Нравится» у записи, где бы она ни была: в ленте или в группе.
    func likeAny(_ postId: Int64) {
        if let group = state.groups.first(where: { g in g.posts.contains(where: { $0.id == postId }) }) {
            toggleGroupPostLike(group.id, postId)
        } else {
            toggleLike(postId)
        }
    }

    /// Работаем с настоящим сервером (не встроенным демо).
    private var serverMode: Bool { net.demo == nil }

    /// Запись на сервере: пришла оттуда или уже ушла туда (номер сервера).
    private func isServerPost(_ postId: Int64) -> Bool { serverMode && postId >= Self.serverIdBase }

    /// Номера сервера — с 10 000 000: номера телефона (newId) меньше.
    static let serverIdBase: Int64 = 10_000_000

    /// Номера сообществ сервера — больше 50 000 000 (у демо-групп номера маленькие).
    static let communityIdBase: Int = 50_000_000

    /// Сообщество на сервере.
    private func isServerGroup(_ groupId: Int) -> Bool { serverMode && groupId > Self.communityIdBase }

    /// Комментарий уже на сервере (номер сервера), а не только что написан здесь.
    private func isServerComment(_ commentId: Int64) -> Bool { commentId >= Self.serverIdBase }

    func toggleLike(_ postId: Int64) {
        updatePosts(postId) { p in p = Self.toggled(p, postId) }
        if let p = state.findPost(postId), p.outboxKey.isEmpty {
            // Своя ещё не ушедшая запись — серверу пока нечего отмечать
            net.queueLike(postId, liked: p.liked)
        }
        refreshNetCounters()
        kickNet()
    }

    /// Новая запись: текст, фото и видео, чек-ин, опрос, место. Пустую (без текста и вложений) не публикуем.
    func publish(_ text: String, media: [Attachment] = [], checkIn draftCheckIn: CheckIn? = nil, poll: PollDraft? = nil, place: SharedPlace? = nil, publishAt: Date? = nil, series: SeriesRef? = nil) {
        Telemetry.track(.postPublished)
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let built = poll.flatMap { $0.build(newId()) }
        if trimmed.isEmpty && media.isEmpty && draftCheckIn == nil && built == nil { return }
        if !postLimiter.allow(nowMs()) {
            tooOften()
            return
        }
        // Отмечать на фото можно только друзей — остальные отметки отбрасываются
        let friendIds = state.following
        let cleanMedia: [Attachment] = media.map { a in
            if a.tags.isEmpty { return a }
            var x = a
            var seen = Set<Int>()
            x.tags = a.tags.filter { friendIds.contains($0.userId) && seen.insert($0.userId).inserted }
            return x
        }
        media.filter(\.isGif).forEach(rememberGif)
        // «Вместе с» — тоже только друзья; подтверждения ставят они сами
        let me = state.me.id
        let checkIn: CheckIn? = draftCheckIn.map { c in
            var x = c
            var seen = Set<Int>()
            x.with = Array(c.with.filter { friendIds.contains($0) && $0 != me && seen.insert($0).inserted }.prefix(maxWith))
            x.witnessed = []
            return x
        }
        // Отложенная: выйдет в publishAt (сервер выпустит сам); чек-ин не откладывается — он про «сейчас»
        let now = clock()
        let later: Date? = publishAt.flatMap { at in
            checkIn == nil && at > now.addingTimeInterval(60) && at <= now.addingTimeInterval(maxScheduleSeconds) ? at : nil
        }
        var post = Post(
            id: newId(), author: state.me, text: trimmed, minutesAgo: 0,
            media: Array(cleanMedia.prefix(Self.maxMedia)), createdAt: later ?? now, checkIn: checkIn, poll: built, place: place
        )
        post.publishAt = later
        // «Продолжение следует»: следующая часть своей серии или новая (номер серии — номер первой части)
        if let series {
            post.series = (series.id > 0 ? Series.next(state.posts, meId: state.me.id, id: series.id) : nil)
                ?? Series.start(post.id, title: series.title)
        }
        // На сервер — через очередь: без сети запись видна сразу и уйдёт, когда сеть появится
        post.outboxKey = net.queuePost(post)
        let before = state
        var next = state
        next.posts.insert(post, at: 0)
        if let checkIn {
            // Чек-ин сам засчитывается в общие цели «Вместе»
            next.together = next.together.afterCheckIn(checkIn)
            next.growth = next.growth.logged(GrowthEvent(type: .checkIn, at: clock(), detail: checkIn.activity))
            // Отклик: что изменилось от чек-ина — полка, цели, план, что откроется дальше
            next.echo = echoFor(checkIn, before: before, after: next)
        }
        state = next
        refreshNetCounters()
        kickNet()
        if let checkIn, !checkIn.with.isEmpty { demoWitnesses(postId: post.id, with: checkIn.with) }
        if let later {
            state.notice = tf("Выйдет %s", scheduleTitle(later))
            watchSchedule(later)
        }
    }

    // MARK: - Черновики и отложенные

    /// Сохранить черновик (тот же id — заменить).
    func saveDraft(_ d: PostDraft) {
        if d.isEmpty { return }
        var x = d
        x.savedAt = clock()
        state.drafts = state.drafts.saved(x)
        state.notice = t("Сохранено в черновики")
    }

    func deleteDraft(_ id: Int64) {
        state.drafts.removeAll { $0.id == id }
    }

    /// Номер для нового черновика.
    func newDraftId() -> Int64 { newId() }

    /// «завтра в 09:00», «20 дек. 2026 г., 18:30» — когда выйдет запись.
    func scheduleTitle(_ at: Date) -> String {
        let cal = Calendar.current
        let time = DateFormatter()
        time.dateFormat = "HH:mm"
        let today = cal.startOfDay(for: clock())
        let day = cal.startOfDay(for: at)
        if day == today { return tf("сегодня в %s", time.string(from: at)) }
        if let tomorrow = cal.date(byAdding: .day, value: 1, to: today), day == tomorrow {
            return tf("завтра в %s", time.string(from: at))
        }
        // Дата — как принято на языке интерфейса
        let f = DateFormatter()
        f.locale = L10n.shared.locale
        f.dateStyle = .medium
        f.timeStyle = .short
        return f.string(from: at)
    }

    /// Пока приложение открыто — в момент выхода перерисовать ленты.
    private func watchSchedule(_ at: Date) {
        guard demoReplies else { return }
        let wait = max(0, at.timeIntervalSince(clock())) + 0.5
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(wait * 1_000_000_000))
            self?.state.scheduleTick += 1
        }
    }

    /// Отложенную — опубликовать сейчас. Ещё не дошла до сервера — подождать отправки.
    func publishNow(_ postId: Int64) {
        guard let p = state.posts.first(where: { $0.id == postId && $0.author.id == state.me.id && $0.publishAt != nil }) else { return }
        if !p.outboxKey.isEmpty && serverMode {
            state.notice = t("Запись ещё отправляется — попробуйте через минуту")
            return
        }
        let now = clock()
        updatePosts(postId) { x in
            x.publishAt = nil
            x.createdAt = now
        }
        state.scheduleTick += 1
        // На сервер — как правка записи (демо-сервер правок не хранит)
        if isServerPost(postId) {
            _ = net.queueCall("PATCH", "/v1/posts/\(postId)", body: ["publishAt": 0], coalesce: "schedule:\(postId)")
            kickNet()
        }
    }

    /// Отложенные с сервера (запланированы на другом телефоне или до
    /// переустановки): добавить те, которых тут нет; вышедшие — показать в ленте.
    @MainActor func syncScheduled() async throws {
        let remote = withLocalMedia(try await net.api.scheduled())
        let ids = Set(remote.map(\.id))
        let known = Set(state.posts.map(\.id))
        var posts = state.posts.map { p -> Post in
            // Здесь ещё ждёт, а на сервере уже вышла — время пришло
            guard p.publishAt != nil, p.outboxKey.isEmpty, isServerPost(p.id), !ids.contains(p.id) else { return p }
            var x = p
            x.publishAt = nil
            return x
        }
        posts += remote.filter { !known.contains($0.id) }
        if posts != state.posts {
            state.posts = posts
            state.scheduleTick += 1
        }
        if let first = state.scheduledPosts.first?.publishAt { watchSchedule(first) }
    }

    // MARK: - Чек-ин со свидетелем

    /// «Да, были вместе» (confirm) или «Не со мной» в чек-ине друга.
    /// Подтверждённый засчитывается и вам: полка, итоги, общие цели.
    /// «Не со мной» снимает отметку целиком — и подтверждение, если было.
    func witness(_ postId: Int64, confirm: Bool) {
        let me = state.me.id
        let post = state.findPost(postId) ?? state.witnessRequests.first(where: { $0.id == postId })
        let credited = state.witnessed.first(where: { $0.postId == postId })
        // Записи может не быть на экране (старая, вне страницы ленты) — тогда хватает засчитанного
        let c = post?.checkIn
        if c == nil && credited == nil { return }
        if let post, c == nil || !(c?.with.contains(me) ?? false) || post.author.id == me { return }
        if confirm && c == nil { return }
        if post != nil {
            updatePosts(postId) { p in
                guard var ci = p.checkIn else { return }
                if confirm {
                    if !ci.witnessed.contains(me) { ci.witnessed.append(me) }
                } else {
                    ci.with.removeAll { $0 == me }
                    ci.witnessed.removeAll { $0 == me }
                }
                p.checkIn = ci
            }
        }
        guard let credit = c?.asWitness ?? credited?.checkIn else { return }
        let authorId = post?.author.id ?? credited?.authorId ?? 0
        let at = post?.createdAt ?? credited?.at ?? clock()
        let had = credited != nil
        if confirm && !had {
            // Километры и книги — и в ваши общие цели «Вместе»; передумали — заберём ровно то же
            let shares = state.together.checkInShares(credit)
            state.witnessed.append(WitnessedCheckIn(postId: postId, authorId: authorId, checkIn: credit, at: at, goals: shares))
            state.together = state.together.withShares(shares)
            state.growth = state.growth.logged(GrowthEvent(type: .checkIn, at: clock(), detail: credit.activity))
            state.notice = t("Засчитано и вам")
        } else if !confirm {
            if let credited { state.together = state.together.withdraw(credited.goals ?? [:]) }
            state.witnessed.removeAll { $0.postId == postId }
        }
        state.witnessRequests.removeAll { $0.id == postId }
        // Встреча подтверждена — капсулы между нами открываются (сервер сделает то же)
        if confirm { openCapsulesWith(authorId) }
        // На сервер — через очередь
        if !serverMode || isServerPost(postId) {
            _ = net.queueCall(confirm ? "POST" : "DELETE", "/v1/posts/\(postId)/witness", coalesce: "witness:\(postId)")
            kickNet()
        }
    }

    /// Что ждёт ответа «были вместе?» и кто подтвердил мои чек-ины. С
    /// сервером — при входе и обновлении ленты; демо-сервер тоже умеет.
    @MainActor func syncWitness() async throws {
        let waiting = try await net.api.witnessRequests()
        var mine: [Int64: CheckIn] = [:]
        let serverId = net.session.userId
        if serverMode && serverId > 0, let page = try? await net.api.userPosts(serverId, nil, limit: 30) {
            for p in page.items { if let c = p.checkIn, !c.with.isEmpty { mine[p.id] = c } }
        }
        // Новые запросы — в ленту активности (один раз)
        var known = Set(state.witnessRequests.map(\.id))
        known.formUnion(state.activity.filter { $0.kind == .witness }.map(\.targetId))
        for p in waiting where !known.contains(p.id) {
            record(.witness, p.author, targetId: p.id, preview: p.checkIn.map { "\($0.emoji) \($0.displayTitle)" } ?? "")
        }
        let done = Set(state.witnessed.map(\.postId))
        state.witnessRequests = withLocalMedia(waiting).filter { !state.blocked.contains($0.author.id) && !done.contains($0.id) }
        if !mine.isEmpty {
            state.posts = state.posts.map { p in
                guard let srv = mine[p.id], var own = p.checkIn else { return p }
                var x = p
                own.with = srv.with
                own.witnessed = srv.witnessed
                x.checkIn = own
                return x
            }
        }
    }

    /// Демо: друзья без сервера подтверждают «были вместе» через пару секунд.
    private func demoWitnesses(postId: Int64, with: [Int]) {
        guard demoReplies else { return }
        let demo = with.filter { !isServerPerson($0) }
        if demo.isEmpty { return }
        let createdAt = state.posts.first(where: { $0.id == postId })?.createdAt
        Task { @MainActor [weak self] in
            for id in demo {
                try? await Task.sleep(nanoseconds: 2_500_000_000)
                guard let self, let person = Demo.person(id) else { continue }
                let me = self.state.me.id
                // Номер записи мог смениться на номер сервера — ищем по времени
                guard let post = self.state.posts.first(where: { $0.author.id == me && $0.createdAt == createdAt && $0.checkIn != nil }) else { return }
                self.state.posts = self.state.posts.map { p in
                    guard p.id == post.id, var ci = p.checkIn, ci.with.contains(id) else { return p }
                    var x = p
                    if !ci.witnessed.contains(id) { ci.witnessed.append(id) }
                    x.checkIn = ci
                    return x
                }
                self.record(.witnessed, person, targetId: post.id, preview: post.checkIn.map { "\($0.emoji) \($0.displayTitle)" } ?? "")
                self.notify(Nudges.witnessed(person, postId: post.id))
                self.openCapsulesWith(id)
            }
        }
    }

    // MARK: - «Капсулы встречи»

    /// Запечатать послание другу до следующей встречи. nil — получилось; иначе — почему нет.
    @discardableResult
    func sealCapsule(_ friendId: Int, text: String) -> String? {
        let clean = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Capsules.maxText))
        if clean.isEmpty { return t("Напишите, что положить в капсулу") }
        if !state.friends.contains(where: { $0.id == friendId }) { return t("Капсулу можно оставить только другу") }
        if !Capsules.canSeal(state.capsules, meId: state.me.id, friendId: friendId) {
            return tf("Не больше %s запечатанных капсул одному человеку", Capsules.maxSealed)
        }
        let toServer = serverMode && isServerPerson(friendId)
        let c = MeetingCapsule(id: newId(), fromId: state.me.id, toId: friendId, createdAt: clock(), text: clean, pending: toServer)
        state.capsules.insert(c, at: 0)
        state.notice = t("Капсула запечатана — откроется, когда встретитесь")
        if toServer {
            _ = net.queueCall("POST", "/v1/capsules", body: ["to": Directory.remote(friendId), "text": clean], coalesce: "capsule:\(c.id)")
            kickNet()
        }
        return nil
    }

    /// Удалить: свою — в любой момент, полученную — после того как открылась.
    func deleteCapsule(_ id: Int64) {
        guard let c = state.capsules.first(where: { $0.id == id }) else { return }
        if c.fromId != state.me.id && c.sealed { return }
        state.capsules.removeAll { $0.id == id }
        if serverMode && !c.pending {
            _ = net.queueCall("DELETE", "/v1/capsules/\(id)", coalesce: "capsule-del:\(id)")
            kickNet()
        }
    }

    /// Встреча с другом подтверждена: открыть капсулы между нами.
    private func openCapsulesWith(_ friendId: Int) {
        let r = Capsules.open(state.capsules, meId: state.me.id, friendId: friendId, now: clock())
        if r.opened == 0 { return }
        state.capsules = r.list
        state.notice = t("Вы встретились — капсулы открылись ✦")
        record(.capsuleOpened, personById(friendId), count: r.opened)
    }

    /// Капсулы с сервера: он главный. Открылись, пока нас не было, — в колокольчик.
    @MainActor func syncCapsules() async throws {
        let remote = try await net.api.capsules()
        let me = state.me.id
        let opened = Dictionary(grouping: Capsules.newlyOpened(before: state.capsules, after: remote)) { $0.peer(me) }
        for (peer, list) in opened { record(.capsuleOpened, personById(peer), count: list.count) }
        // Ещё не дошедшие до сервера — оставить, пока сервер не вернёт такую же; демо-друзьям — тоже
        let waiting = state.capsules.filter { c in
            (c.pending && !remote.contains { $0.text == c.text && $0.toId == c.toId }) || (!c.pending && !isServerPerson(c.peer(me)))
        }
        state.capsules = (waiting + remote).sorted { $0.createdAt > $1.createdAt }
    }

    /// Человек по номеру: друг, демо или знакомый с сервера.
    private func personById(_ id: Int) -> User? {
        state.friends.first { $0.id == id } ?? Demo.person(id) ?? Directory.get(id)
    }

    // MARK: - «Продолжение следует»

    /// Открыть серию: части по порядку; с сервера — те, что есть только там.
    func openSeries(_ id: Int64) {
        state.openSeriesId = id
        state.seriesRemote = []
        guard isServerPost(id), demoReplies else { return }
        Task { @MainActor [weak self] in
            guard let self, let r = try? await self.net.api.series(id), self.state.openSeriesId == id else { return }
            let shown = self.withLocalMedia(r.posts)
            self.state.seriesRemote = shown
            // Сервер помнит, жду ли я — телефон мог забыть (переустановка)
            if r.following && self.state.seriesKnown[id] == nil {
                self.state.seriesKnown[id] = shown.compactMap { $0.series?.part }.max() ?? 0
            }
        }
    }

    func closeSeries() {
        state.openSeriesId = nil
        state.seriesRemote = []
    }

    /// Открыть запись поверх экрана (часть серии): лист серии закрывается, её части остаются под рукой.
    func openPost(_ id: Int64) {
        state.openPostId = id
        state.openSeriesId = nil
        state.activityOpen = false
        state.searchOpen = false
    }

    /// «Ждать продолжения»: о новой части скажет колокольчик (и пуш с сервера).
    func toggleSeriesFollow(_ id: Int64) {
        let on = state.seriesKnown[id] == nil
        let parts = Series.parts(state.posts + state.olderFeed + state.seriesRemote, id: id)
        if parts.contains(where: { $0.author.id == state.me.id }) { return }
        if on {
            state.seriesKnown[id] = parts.compactMap { $0.series?.part }.max() ?? 0
            state.notice = t("Скажем, когда выйдет продолжение")
        } else {
            state.seriesKnown[id] = nil
        }
        if isServerPost(id) {
            _ = net.queueCall(on ? "PUT" : "DELETE", "/v1/series/\(id)/follow", body: [:], coalesce: "series:\(id)")
            kickNet()
        }
    }

    /// Вышли новые части серий, которых я жду — в колокольчик (один раз каждая).
    private func noticeSeriesParts() {
        if state.seriesKnown.isEmpty { return }
        let r = Series.fresh(state.posts + state.olderFeed, meId: state.me.id, known: state.seriesKnown)
        if r.posts.isEmpty { return }
        state.seriesKnown = r.known
        for p in r.posts {
            guard let s = p.series else { continue }
            record(.seriesPart, p.author, targetId: p.id, preview: "\(s.part) · \(s.title)")
        }
    }

    private func echoFor(_ c: CheckIn, before: UiState, after: UiState) -> CheckInEcho {
        let kind = shelfKind(c.activity)
        let shelfAfter = after.shelf
        let rec = kind == "film" || kind == "book" ? after.recommendations(kind, limit: 1, shelf: shelfAfter).first : nil
        return checkInEcho(
            c, shelfBefore: before.shelf, shelfAfter: shelfAfter,
            togetherBefore: before.together, togetherAfter: after.together,
            plan: c.activity == "run" ? after.runPlan : nil,
            kmBefore: before.movedKm, kmAfter: after.movedKm, recommendation: rec
        ) { id in Demo.person(id)?.firstName ?? "" }
    }

    func dismissEcho() {
        state.echo = nil
    }

    // MARK: - Полка, память, рекомендации

    func openShelf(_ tab: ShelfTab = .films) {
        openProfileSection(.shelf)
        state.shelfTab = tab
    }

    func selectShelfTab(_ tab: ShelfTab) {
        state.shelfTab = tab
    }

    /// «Хочу посмотреть» / «Хочу прочитать» — в планы на полке, без записи в ленте.
    func planOnShelf(_ kind: String, _ subject: String) {
        let activity = kind == "book" ? "book" : "movie"
        if state.shelf.keys.contains(shelfKey(activity, subject)) { return }
        state.shelfMarks.append(ShelfMark(activity: activity, subject: subject.trimmingCharacters(in: .whitespacesAndNewlines),
                                          rating: 0, status: BookStatus.want.id, at: clock()))
    }

    /// Оценка на полке без записи: поставить звёзды уже отмеченному.
    func rateOnShelf(_ activity: String, _ subject: String, _ rating: Int) {
        let r = min(5, max(1, rating))
        let status = shelfKind(activity) == "book" ? BookStatus.done.id : ""
        state.shelfMarks.append(ShelfMark(activity: activity, subject: subject.trimmingCharacters(in: .whitespacesAndNewlines),
                                          rating: r, status: status, at: clock()))
    }

    /// «Не моё» — больше не советовать.
    func dismissRecommendation(_ key: String) {
        state.dismissedRecs.insert(key)
    }

    /// Любимое из знакомства: на полку с пятью звёздами — первые рекомендации сразу.
    func addFavorites(_ picks: [CatalogTitle]) {
        if picks.isEmpty { return }
        let now = clock()
        let existing = state.shelfMarks
        let marks: [ShelfMark] = picks.filter { p in
            !existing.contains { $0.key == shelfKey(p.kind == "book" ? "book" : "movie", p.title) }
        }.map { p in
            ShelfMark(activity: p.kind == "book" ? "book" : "movie", subject: p.title, rating: 5,
                      status: p.kind == "book" ? BookStatus.done.id : "", at: now)
        }
        state.shelfMarks += marks
        state.growth = state.growth.logged(GrowthEvent(type: .onboardingDone, at: now, detail: "\(picks.count)"))
    }

    /// «В этот день» закрыли — до завтра не показываем.
    func dismissMemory() {
        state.memorySeen = dayKey(clock())
    }

    // MARK: - Приглашения и журнал роста

    /// Приглашение к действию: текст со ссылкой для «Поделиться»; в журнал — что отправили.
    @discardableResult
    func invite(_ action: InviteAction, targetId: String = "", title: String = "") -> String {
        let s = state
        // Демо-аккаунт зовут «Гость» — от его имени не подписываемся
        let from: String = s.me.handle == LocalAuth.demoLogin ? "" : s.me.firstName
        let invite = Invite(code: s.inviteCode, action: action, targetId: targetId, from: from)
        log(.inviteSent, action.id + (targetId.isEmpty ? "" : ":\(targetId)"))
        return Invites.message(invite, title: title)
    }

    func logCardShared(_ what: String) { log(.cardShared, what) }

    func logFeedback(_ idea: Bool) { log(.feedback, idea ? "idea" : "bug") }

    private func log(_ type: GrowthEventType, _ detail: String) {
        state.growth = state.growth.logged(GrowthEvent(type: type, at: clock(), detail: detail))
    }

    /// Открыли приложение по ссылке-приглашению. Своя ссылка — просто
    /// открываем, к чему она; чужая — запоминаем, кто позвал (если это
    /// новый человек без записей — он пришёл по приглашению).
    func openInvite(_ invite: Invite) {
        let own = invite.code == state.inviteCode
        let now = clock()
        var growth = state.growth.logged(GrowthEvent(type: .inviteOpened, at: now, detail: invite.code))
        var invitedBy = state.invitedBy
        if !own && invitedBy == nil && state.myPosts.isEmpty {
            invitedBy = invite
            growth = growth.logged(GrowthEvent(type: .joinedByInvite, at: now, detail: invite.code))
        }
        state.growth = growth
        state.invitedBy = invitedBy
        state.openedInvite = own ? nil : invite
        routeInvite(invite)
    }

    func dismissInvite() {
        state.openedInvite = nil
    }

    /// К чему зовёт приглашение — туда и ведём.
    private func routeInvite(_ invite: Invite) {
        let section: TogetherSection
        switch invite.action {
        case .drawing: section = .drawing
        case .book: section = .sharing
        case .outing: section = .outings
        case .lesson: section = .skills
        case .journey: section = .journeys
        case .cache: section = .caches
        case .shelf:
            openShelf(.forYou)
            return
        case .app:
            return
        }
        selectTab(.together)
        selectTogetherSection(section)
    }

    // MARK: - Чек-ины

    /// Свой чек-ин. nil — создан; иначе — что не так.
    @discardableResult
    func createCheckInTemplate(emoji: String, title: String, unit: String, hint: String) -> String? {
        let name = String(title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
        if name.isEmpty { return t("Назовите чек-ин") }
        let exists = state.checkInTemplates.contains { $0.title.lowercased() == name.lowercased() }
            || checkInActivities.contains { t($0.title).lowercased() == name.lowercased() }
        if exists { return t("Такой чек-ин уже есть") }
        let template = CheckInTemplate(
            id: "custom-" + String(UUID().uuidString.prefix(8)).lowercased(),
            emoji: emoji.isEmpty ? "⭐" : emoji, title: name,
            unit: String(unit.trimmingCharacters(in: .whitespaces).prefix(12)),
            hint: String(hint.trimmingCharacters(in: .whitespaces).prefix(60))
        )
        state.checkInTemplates.insert(template, at: 0)
        return nil
    }

    func deleteCheckInTemplate(_ id: String) {
        state.checkInTemplates.removeAll { $0.id == id }
    }

    /// Комментарий к записи в ленте или в группе.
    func addComment(_ postId: Int64, _ text: String, replyTo: String? = nil, sticker: Attachment? = nil, media: [Attachment] = []) {
        Telemetry.track(.commentSent)
        let trimmed = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1000))
        let files = Array(media.prefix(Self.maxCommentMedia))
        if trimmed.isEmpty && sticker == nil && files.isEmpty { return }
        if let target = state.findPost(postId), target.commentsOff, target.author.id != state.me.id {
            state.notice = t("Автор выключил комментарии")
            return
        }
        if !commentLimiter.allow(nowMs()) {
            tooOften()
            return
        }
        var comment = Comment(id: newId(), author: state.me, text: trimmed, createdAt: clock(), replyTo: replyTo, sticker: sticker)
        comment.media = files
        updatePosts(postId) { p in
            p.comments += 1
            p.commentList.append(comment)
        }
        files.filter(\.isGif).forEach { rememberGif($0) }
        guard isServerPost(postId) else { return }
        if files.isEmpty {
            sendComment(postId, comment)
        } else {
            // С файлами — через очередь: сначала загрузки, потом сам комментарий;
            // переживёт и обрыв сети, и закрытое приложение
            queuedComments[comment.id] = net.queueComment(postId, comment)
            kickNet()
        }
    }

    /// Сколько фото, видео и гифок — в одном комментарии (как на сервере).
    static let maxCommentMedia = 4

    /// Комментарии с файлами, что ещё в очереди: номер на телефоне → ключ очереди.
    @ObservationIgnored private var queuedComments: [Int64: String] = [:]

    /// В какой записи (ленты или группы) этот комментарий.
    private func postOfComment(_ commentId: Int64) -> Int64? {
        if let p = state.posts.first(where: { p in p.commentList.contains { $0.id == commentId } }) { return p.id }
        for g in state.groups {
            if let p = g.posts.first(where: { p in p.commentList.contains { $0.id == commentId } }) { return p.id }
        }
        return nil
    }

    /// Тот же комментарий под номером сервера.
    private static func renumbered(_ c: Comment, _ id: Int64) -> Comment {
        var x = Comment(id: id, author: c.author, text: c.text, minutesAgo: c.minutesAgo, createdAt: c.createdAt,
                        likeCount: c.likeCount, likedByMe: c.likedByMe, replyTo: c.replyTo, sticker: c.sticker)
        x.media = c.media
        return x
    }

    /// Фото, видео и гифки комментариев с сервера — скачать и показывать копию.
    @MainActor private func fetchCommentMedia(_ postId: Int64, _ comments: [Comment]) async {
        let n = net
        for c in comments where c.media.contains(where: { n.isRemote($0.fileName) }) {
            var local: [Attachment] = []
            for a in c.media {
                if n.isRemote(a.fileName), let f = try? await n.fetchMedia(a.fileName, ext: AppModel.mediaExt(a)) {
                    var x = a
                    x.fileName = n.mediaRef(f)
                    local.append(x)
                } else {
                    local.append(a)
                }
            }
            let commentId = c.id
            updatePosts(postId) { p in
                p.commentList = p.commentList.map { x -> Comment in
                    guard x.id == commentId else { return x }
                    var y = x
                    y.media = local
                    return y
                }
            }
        }
    }

    /// Комментарий — на сервер; ответ — тот же комментарий с номером сервера. Не ушёл — убрать.
    private func sendComment(_ postId: Int64, _ comment: Comment) {
        let n = net
        Task { @MainActor [weak self] in
            let saved: Comment
            do {
                saved = try await n.api.addComment(postId, comment, key: n.newKey())
            } catch {
                self?.updatePosts(postId) { p in
                    p.comments = max(0, p.comments - 1)
                    p.commentList.removeAll { $0.id == comment.id }
                }
                self?.state.notice = t("Комментарий не отправлен — проверьте сеть")
                return
            }
            self?.updatePosts(postId) { p in
                p.commentList = p.commentList.map { $0.id == comment.id ? saved : $0 }
            }
        }
    }

    /// Комментарии записи с сервера — при открытии обсуждения.
    private func loadComments(_ postId: Int64) {
        if !isServerPost(postId) { return }
        let n = net
        Task { @MainActor [weak self] in
            guard let list = try? await n.api.comments(postId), let self else { return }
            let meId = self.state.me.id
            // Свои, что ещё отправляются (номер телефона), — остаются в конце
            self.updatePosts(postId) { p in
                let pending: [Comment] = p.commentList.filter { !self.isServerComment($0.id) && $0.author.id == meId }
                p.commentList = list + pending
                p.comments = list.count + pending.count
            }
            self.peopleChanged()
            await self.fetchCommentMedia(postId, list)
        }
    }

    /// Пожаловаться на чужой комментарий: он скрывается у вас. Когда
    /// появится сервер, жалоба уйдёт модераторам.
    func reportComment(_ commentId: Int64) {
        state.reportedComments.insert(commentId)
    }

    /// Свой комментарий можно удалить.
    func deleteComment(_ postId: Int64, _ commentId: Int64) {
        let meId = state.me.id
        guard let post = state.findPost(postId) else { return }
        // Свой — всегда; под своей записью — любой
        let mineToo = post.author.id == meId
        let allowed = post.commentList.contains { $0.id == commentId && ($0.author.id == meId || mineToo) }
        if !allowed { return }
        let removed = post.commentList.first { $0.id == commentId }
        updatePosts(postId) { p in
            p.commentList.removeAll { $0.id == commentId }
            p.comments = max(0, p.comments - 1)
        }
        if isServerPost(postId) && isServerComment(commentId) { net.queueCall("DELETE", "/v1/comments/\(commentId)") }
        // Ещё в очереди — снять (уже ушёл — удалится на сервере, когда придёт номер)
        if let key = queuedComments.removeValue(forKey: commentId) { net.discard(key) }
        // Свои файлы комментария на телефоне больше не нужны
        if let removed, removed.author.id == meId {
            removed.media.filter { !net.isRemote($0.fileName) }.forEach { MediaFiles.delete($0) }
        }
        kickNet()
    }

    /// «Нравится» комментарию к записи — в ленте или в группе.
    func toggleCommentLike(_ postId: Int64, _ commentId: Int64) {
        updatePosts(postId) { p in
            p.commentList = p.commentList.map { Self.flipLike($0, commentId) }
        }
        if !isServerPost(postId) || !isServerComment(commentId) { return }
        let comment = state.findPost(postId)?.commentList.first { $0.id == commentId }
        guard let liked = comment?.liked else { return }
        net.queueCall(liked ? "PUT" : "DELETE", "/v1/comments/\(commentId)/like", coalesce: "clike:\(commentId)")
        kickNet()
    }

    /// Изменить запись — где бы она ни была: свои, в группах, лента с сервера, «Интересное».
    private func updatePosts(_ postId: Int64, _ change: (inout Post) -> Void) {
        // И в страницах ленты и «Интересного»: иначе перерисовка (скачалось фото) вернула бы старое
        feedPager?.update(postId) { post in
            var p = post
            change(&p)
            return p
        }
        explorePager?.update(postId) { post in
            var p = post
            change(&p)
            return p
        }
        state.posts = state.posts.map { post in
            var p = post
            if p.id == postId { change(&p) }
            return p
        }
        if state.olderFeed.contains(where: { $0.id == postId }) {
            state.olderFeed = state.olderFeed.map { post in
                var p = post
                if p.id == postId { change(&p) }
                return p
            }
        }
        if state.explore.contains(where: { $0.id == postId }) {
            state.explore = state.explore.map { post in
                var p = post
                if p.id == postId { change(&p) }
                return p
            }
        }
        let inPerson = state.personPosts.values.contains { l in l.contains { $0.id == postId } }
        if inPerson {
            state.personPosts = state.personPosts.mapValues { list in
                list.map { post in
                    var p = post
                    if p.id == postId { change(&p) }
                    return p
                }
            }
        }
        state.groups = state.groups.map { group in
            var g = group
            g.posts = g.posts.map { post in
                var p = post
                if p.id == postId { change(&p) }
                return p
            }
            return g
        }
    }

    func openComments(_ postId: Int64) {
        state.commentsPrismId = nil
        state.commentsPostId = postId
        loadComments(postId)
    }

    func openPrismComments(_ prismId: Int64) {
        state.commentsPostId = nil
        state.commentsPrismId = prismId
        loadPrismComments(prismId)
    }

    func closeComments() {
        state.commentsPostId = nil
        state.commentsPrismId = nil
    }

    func openMedia(_ attachment: Attachment) {
        state.viewing = attachment
    }

    func closeMedia() {
        state.viewing = nil
    }

    /// Дружба взаимная. Уже друзья — удалить из друзей (интерфейс сначала
    /// спрашивает «Удалить из друзей?»); заявка ждёт ответа — отозвать её;
    /// человек сам прислал заявку — сразу друзья; иначе уходит заявка.
    /// В демо её принимает любой человек через несколько секунд.
    func toggleFriend(_ userId: Int) {
        if userId == state.me.id || state.blocked.contains(userId) { return }
        if isServerPerson(userId) {
            toggleServerFriend(userId)
            return
        }
        if state.following.contains(userId) {
            removeFriend(userId)
        } else if state.sentRequests.contains(userId) {
            acceptTasks.removeValue(forKey: userId)?.cancel()
            state.sentRequests.remove(userId)
        } else if state.followRequests.contains(userId) {
            approveRequest(userId)
        } else {
            state.sentRequests.insert(userId)
            scheduleAcceptance(userId)
        }
    }

    /// Удалить из друзей: записи закрытого профиля и «Истории» человека уходят.
    func removeFriend(_ userId: Int) {
        declined.insert(userId)
        state.following.remove(userId)
        state.closeFriends.remove(userId)
        if isServerPerson(userId) {
            // Дружба взаимная: удалить — и отписаться, и убрать его из подписчиков
            // (мои записи и истории ему больше не видны)
            net.queueCall("DELETE", "/v1/users/\(userId)/follow", coalesce: "follow:\(userId)")
            net.queueCall("DELETE", "/v1/me/followers/\(userId)", coalesce: "follower:\(userId)")
            pushCloseFriends()
            kickNet()
        }
    }

    /// «Близкие друзья» — на сервер целиком (только люди с сервера).
    private func pushCloseFriends() {
        if !serverMode { return }
        let ids: [Int] = state.closeFriends.filter { isServerPerson($0) }.sorted()
        let body: JSONObject = ["ids": ids]
        net.queueCall("PUT", "/v1/me/close-friends", body: body, coalesce: "close-friends")
    }

    /// Подписка на человека с сервера. Дружба в Memory взаимная, поэтому
    /// «Принять» заявку — это и принять, и подписаться в ответ.
    private func toggleServerFriend(_ userId: Int) {
        let s0 = state
        if s0.following.contains(userId) {
            removeFriend(userId)
        } else if s0.sentRequests.contains(userId) {
            state.sentRequests.remove(userId)
            net.queueCall("DELETE", "/v1/users/\(userId)/follow", coalesce: "follow:\(userId)")
        } else if s0.followRequests.contains(userId) {
            approveRequest(userId)
        } else {
            state.sentRequests.insert(userId)
            followOnServer(userId)
        }
        kickNet()
    }

    /// Подписаться: открытый профиль — сразу друзья, закрытый — заявка ждёт ответа.
    private func followOnServer(_ userId: Int) {
        let n = net
        Task { @MainActor [weak self] in
            let answer: String
            do {
                answer = try await n.api.follow(userId)
            } catch {
                // Нет сети — уйдёт из очереди; ответ узнаем при следующей сверке
                n.queueCall("PUT", "/v1/users/\(userId)/follow", coalesce: "follow:\(userId)")
                return
            }
            guard let self else { return }
            if answer == "following" {
                self.state.sentRequests.remove(userId)
                self.state.following.insert(userId)
            }
            await self.refreshFeedNow()
        }
    }

    /// Подписки с сервера: на кого подписан, чьи заявки ждут, мои заявки.
    /// Демо-друзья остаются как есть.
    @MainActor func syncFollows() async throws {
        let n = net
        let followingPeople: [User] = try await n.api.following()
        let sentPeople: [User] = try await n.api.sentRequests()
        let incomingPeople: [User] = try await n.api.followRequests()
        let following: Set<Int> = Set(followingPeople.map(\.id))
        let sent: Set<Int> = Set(sentPeople.map(\.id))
        let incoming: [Int] = incomingPeople.map(\.id)
        // Не пришёл список — чёрный список не трогаем
        let blockedRaw: [Int]? = try? await n.api.blocked()
        var blockedOnServer: Set<Int>? = blockedRaw.map { raw in Set(raw.map { Directory.local($0) }) }
        // Блокировки, что ещё в очереди, — важнее ответа сервера (он о них пока не знает)
        if blockedOnServer != nil {
            for (id, on) in pendingBlocks() {
                if on {
                    blockedOnServer?.insert(id)
                } else {
                    blockedOnServer?.remove(id)
                }
            }
        }
        var s = state
        let keepFollowing: Set<Int> = s.following.filter { !isServerPerson($0) }
        let keepSent: Set<Int> = s.sentRequests.filter { !isServerPerson($0) }
        let keepIncoming: [Int] = s.followRequests.filter { !isServerPerson($0) }
        let blocked = s.blocked
        let newIncoming: [Int] = incoming.filter { !blocked.contains($0) }
        s.following = keepFollowing.union(following)
        s.sentRequests = keepSent.union(sent)
        s.followRequests = keepIncoming + newIncoming
        // Чёрный список людей с сервера — как на сервере (разблокировали на другом телефоне — и здесь)
        if let blockedOnServer {
            let keepBlocked: Set<Int> = s.blocked.filter { !isServerPerson($0) }
            s.blocked = keepBlocked.union(blockedOnServer)
        }
        state = s
        peopleChanged()
    }

    /// Блокировки в очереди: номер человека → true (заблокировать) или false (разблокировать).
    /// Позднее действие важнее раннего.
    private func pendingBlocks() -> [Int: Bool] {
        var out: [Int: Bool] = [:]
        for op in net.outbox.all() where op.kind == .call {
            guard let o = Json.parse(op.payload) else { continue }
            let c = Json.string(o, "coalesce")
            if !c.hasPrefix("block:") { continue }
            guard let id = Int(c.dropFirst(6)) else { continue }
            out[id] = Json.string(o, "method") == "PUT"
        }
        return out
    }

    /// Таймеры демо-ответа на заявки: один на человека.
    @ObservationIgnored private var acceptTasks: [Int: Task<Void, Never>] = [:]

    /// В демо любой человек принимает заявку в друзья через 4–15 секунд.
    private func scheduleAcceptance(_ userId: Int) {
        guard demoReplies else { return }
        acceptTasks.removeValue(forKey: userId)?.cancel()
        acceptTasks[userId] = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: UInt64.random(in: 4_000_000_000...15_000_000_000))
            guard !Task.isCancelled, let self else { return }
            self.acceptTasks[userId] = nil
            self.acceptSentRequest(userId)
        }
    }

    /// Человек принял вашу заявку: вы друзья, записи видны, приходит уведомление.
    func acceptSentRequest(_ userId: Int) {
        guard state.sentRequests.contains(userId) else { return }
        state.sentRequests.remove(userId)
        state.followRequests.removeAll { $0 == userId }
        state.following.insert(userId)
        if let person = Demo.person(userId) {
            record(.friendAccepted, person)
            notify(Nudges.requestAccepted(person))
        }
    }

    /// Принять заявку в друзья: человек становится другом.
    func approveRequest(_ userId: Int) {
        acceptTasks.removeValue(forKey: userId)?.cancel()
        state.followRequests.removeAll { $0 == userId }
        state.sentRequests.remove(userId)
        state.following.insert(userId)
        if isServerPerson(userId) {
            net.queueCall("POST", "/v1/me/requests/\(userId)/accept")
            net.queueCall("PUT", "/v1/users/\(userId)/follow", coalesce: "follow:\(userId)")
            kickNet()
        }
    }

    /// Отклонить заявку: человек не узнает об этом, заявка просто исчезает.
    func declineRequest(_ userId: Int) {
        declined.insert(userId)
        state.followRequests.removeAll { $0 == userId }
        if isServerPerson(userId) {
            net.queueCall("DELETE", "/v1/me/requests/\(userId)")
            kickNet()
        }
    }

    /// Кого отклонили или удалили из друзей: в демо они больше не присылают заявок сами.
    @ObservationIgnored private var declined: Set<Int> = []

    /// Новая заявка в друзья ко мне — от любого, кто не в чёрном списке и ещё не друг.
    func receiveFriendRequest(_ userId: Int) {
        guard let person = Demo.person(userId), userId != state.me.id,
              !state.followRequests.contains(userId), !state.blocked.contains(userId),
              !state.following.contains(userId), !state.sentRequests.contains(userId) else { return }
        state.followRequests.insert(userId, at: 0)
        record(.friendRequest, person)
        notify(Nudges.followRequest(person, common: person.interests.filter { state.me.interests.contains($0) }))
    }

    // MARK: - Чаты

    func openChat(_ id: Int) {
        state.tab = .chats
        state.openChatId = id
        // Страница человека остаётся под перепиской: «назад» вернёт на неё
        state.returnToChatId = nil
        state.chats = state.chats.map { chat in
            var c = chat
            if c.id == id { c.unread = 0 }
            return c
        }
        sendRead(id)
    }

    func closeChat() {
        state.openChatId = nil
    }

    /// «Написать» со страницы человека: существующая переписка или новая.
    func writeTo(_ userId: Int) {
        guard let person = Demo.person(userId) else { return }
        if let existing = state.chats.first(where: { $0.peer.id == userId }) {
            openChat(existing.id)
            return
        }
        if isServerPerson(userId) {
            // Человек с сервера: номер переписки выдаёт сервер (у пары она одна)
            let n = net
            Task { @MainActor [weak self] in
                guard let id = try? await n.api.directChat(Directory.remote(userId)) else {
                    self?.state.notice = t("Не получилось — проверьте сеть")
                    return
                }
                guard let self else { return }
                if !self.state.chats.contains(where: { $0.id == id }) {
                    self.state.chats.insert(Chat(id: id, peer: person, messages: []), at: 0)
                }
                self.openChat(id)
            }
            return
        }
        let id = (state.chats.map(\.id).max() ?? 0) + 1
        state.chats.insert(Chat(id: id, peer: person, messages: []), at: 0)
        openChat(id)
    }

    /// Отправка. В демо собеседник «печатает» и через пару секунд отвечает —
    /// чтобы переписку можно было почувствовать без сервера.
    /// shared — целиком отправленная запись, история или PRISM: чьё и что ещё;
    /// pollCopy — опрос из записи (новый, с чистыми голосами); postRef — репост внутри записи — карточкой.
    func send(_ chatId: Int, _ text: String, attachments: [Attachment] = [], replyTo: ReplyRef? = nil,
              poll: PollDraft? = nil, place: SharedPlace? = nil,
              shared: SharedFrom? = nil, pollCopy: Poll? = nil, postRef: PostRef? = nil) {
        Telemetry.track(.messageSent)
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let drafted: Poll? = poll.flatMap { $0.build(newId()) }
        let built: Poll? = drafted ?? pollCopy.map { $0.fresh(id: newId()) }
        let extra: Bool = shared != nil || postRef != nil
        if trimmed.isEmpty && attachments.isEmpty && built == nil && place == nil && !extra { return }
        if !messageLimiter.allow(nowMs()) {
            tooOften()
            return
        }
        // Секретная переписка: на сервер ушёл бы только конверт; демо-собеседник его расшифровывает своим ключом
        let secretChat: Chat? = state.chats.first(where: { $0.id == chatId && $0.secret })
        if let secretChat, !trimmed.isEmpty {
            let sealed = sealFor(secretChat, trimmed)
            lastEnvelope = sealed
            guard let envelope = sealed, peerOpen(secretChat, envelope) == trimmed else { return }
        }
        var outgoing = Message(
            id: newId(), fromMe: true, text: trimmed, time: Self.now(),
            attachments: Array(attachments.prefix(Self.maxMedia)),
            replyTo: replyTo, poll: built, place: place
        )
        outgoing.shared = shared
        outgoing.post = postRef
        outgoing.pending = true
        append(chatId, outgoing)
        // На сервер — через очередь. Секретная переписка: текст — конвертом, файлы
        // шифруются на телефоне своим ключом (FileCrypto), а ключ едет в имени
        // вложения, запечатанный ключом переписки, — сервер ничего не прочтёт
        var wire = outgoing
        var fileKeys: [String: String] = [:]
        if let secretChat {
            wire.text = trimmed.isEmpty ? "" : (lastEnvelope ?? "")
            var sealedAttachments: [Attachment] = []
            for a in outgoing.attachments {
                let key: String = FileKey.random().encoded()
                guard let sealed = sealFor(secretChat, key) else { continue }
                fileKeys[a.id] = key
                var x = a
                x.name = FileCrypto.sealed + sealed
                x.tags = []
                sealedAttachments.append(x)
            }
            wire.attachments = sealedAttachments
        }
        lastFileKeys = fileKeys
        let hasText: Bool = !wire.text.isEmpty || !wire.attachments.isEmpty
        let hasExtra: Bool = wire.poll != nil || wire.place != nil || wire.shared != nil || wire.post != nil
        let hasContent: Bool = hasText || hasExtra
        // «Личное» без настоящего сервера — только на этом телефоне (демо-серверу его не знать)
        let localOnly = chatId == personalChatId && !serverMode
        if hasContent && !localOnly {
            net.queueMessage(chatId, wire, secretKeys: fileKeys)
        } else {
            updateMessage(chatId, outgoing.id) { $0.pending = false }
        }
        refreshNetCounters()
        kickNet()
        attachments.filter(\.isGif).forEach(rememberGif)
        // «Личное» — себе: никто не отвечает и не голосует
        if chatId == personalChatId { return }
        // Опрос в переписке: собеседник отвечает голосом через пару секунд
        if let built {
            later(4, 12) { model in
                let pick = Int.random(in: 0..<built.options.count)
                model.updateMessagePoll(chatId, built.id) { $0.addVotes([pick: 1]) }
            }
        }
        guard demoReplies else { return }
        let delays = replyDelays
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(delays.typing * 1_000_000_000))
            self?.setTyping(chatId, true)
            try? await Task.sleep(nanoseconds: UInt64(delays.reply * 1_000_000_000))
            guard let self else { return }
            self.setTyping(chatId, false)
            let reply = Demo.replies[self.replyIndex % Demo.replies.count]
            self.replyIndex += 1
            self.append(chatId, Message(id: self.newId(), fromMe: false, text: reply, time: Self.now()))
            // Открытая переписка — ответ и так на экране; у секретной текст в уведомление не попадает
            if let chat = self.state.chats.first(where: { $0.id == chatId }), !chat.muted, self.state.openChatId != chatId {
                self.notify(Nudges.message(chat.peer, chat.secret ? t("Новое сообщение") : reply, chatId: chatId))
            }
        }
    }

    /// Удалить сообщение. forEveryone = false — только у себя: у собеседника
    /// оно останется. true — у обоих. Пока сервера нет, собеседник — демо, и
    /// на этом телефоне оба варианта убирают сообщение из переписки; с
    /// сервером «у всех» уйдёт собеседнику командой удаления.
    func deleteMessage(_ chatId: Int, _ messageId: Int64, forEveryone: Bool) {
        deletePersonalOnServer(chatId, messageId)
        state.chats = state.chats.map { chat in
            var c = chat
            if c.id == chatId {
                c.messages.removeAll { $0.id == messageId }
                // Удалили закреплённое — полоска вверху уходит
                if c.pinnedId == messageId { c.pinnedId = nil }
            }
            return c
        }
        if forEveryone { deletedForEveryone.insert(messageId) }
    }

    /// «Личное»: удалить и на сервере — со всех своих телефонов.
    private func deletePersonalOnServer(_ chatId: Int, _ messageId: Int64) {
        if chatId != personalChatId || !serverMode { return }
        let chat = state.chats.first { $0.id == chatId }
        guard let m = chat?.messages.first(where: { $0.id == messageId }) else { return }
        if m.sentAt > 0 {
            net.queueCall("DELETE", "/v1/chats/self/messages/\(m.sentAt)")
        } else {
            // Ещё не ушло — снять из очереди (а если как раз уходит — удалить, когда придёт время сервера)
            let keys = net.queuedPersonal(m.id)
            for key in keys { net.discard(key) }
            if keys.isEmpty { net.dropPersonalMessage(m.id) }
        }
        refreshNetCounters()
        kickNet()
    }

    /// Закрепить сообщение вверху переписки; повторно — открепить. Закреплённое одно.
    func togglePin(_ chatId: Int, _ messageId: Int64) {
        state.chats = state.chats.map { chat in
            var c = chat
            if c.id == chatId { c.pinnedId = c.pinnedId == messageId ? nil : messageId }
            return c
        }
    }

    func unpin(_ chatId: Int) {
        state.chats = state.chats.map { chat in
            var c = chat
            if c.id == chatId { c.pinnedId = nil }
            return c
        }
    }

    // MARK: Меню переписки в списке чатов (долгое нажатие)

    /// Закрепить переписку вверху списка; повторно — открепить.
    func toggleChatOnTop(_ chatId: Int) { updateChat(chatId) { $0.onTop.toggle() } }

    /// Без звука: уведомлений нет, непрочитанные не попадают в счётчик на вкладке.
    func toggleChatMute(_ chatId: Int) { updateChat(chatId) { $0.muted.toggle() } }

    func markRead(_ chatId: Int) { updateChat(chatId) { $0.unread = 0 } }

    /// Отметить непрочитанной — чтобы вернуться к переписке позже.
    func markUnread(_ chatId: Int) { updateChat(chatId) { $0.unread = max($0.unread, 1) } }

    /// Очистить историю: сообщения уходят, сама переписка остаётся в списке.
    func clearHistory(_ chatId: Int) {
        updateChat(chatId) { c in
            c.messages = []
            c.pinnedId = nil
            c.unread = 0
        }
        if chatId == personalChatId && serverMode {
            for key in net.queuedPersonal() { net.discard(key) }
            net.queueCall("DELETE", "/v1/chats/self/messages", coalesce: "personal-clear")
            kickNet()
        }
    }

    /// Удалить переписку целиком; открытая — закрывается. «Личное» не удаляется — только очищается.
    func deleteChat(_ chatId: Int) {
        if chatId == personalChatId {
            clearHistory(chatId)
            return
        }
        state.chats.removeAll { $0.id == chatId }
        if state.openChatId == chatId { state.openChatId = nil }
        if state.returnToChatId == chatId { state.returnToChatId = nil }
    }

    private func updateChat(_ chatId: Int, _ change: (inout Chat) -> Void) {
        state.chats = state.chats.map { chat in
            var c = chat
            if c.id == chatId { change(&c) }
            return c
        }
    }

    /// Цитата для ответа на сообщение: автор и начало текста (или что приложено).
    func replyRef(_ chatId: Int, _ message: Message) -> ReplyRef {
        let peer = state.chats.first { $0.id == chatId }?.peer.name ?? ""
        let author = message.fromMe ? state.me.name : peer
        return ReplyRef(messageId: message.id, author: author, preview: String(previewOf(message).prefix(120)))
    }

    /// Переслать сообщение в другую переписку: текст и вложения уходят от
    /// вашего имени с пометкой, чьё оно было. Открывается переписка-получатель.
    func forward(_ fromChatId: Int, _ messageId: Int64, to toChatId: Int) {
        guard let from = state.chats.first(where: { $0.id == fromChatId }),
              let original = from.messages.first(where: { $0.id == messageId }),
              state.chats.contains(where: { $0.id == toChatId }) else { return }
        let copy = forwardedCopy(from, original)
        if toChatId == personalChatId {
            keepPersonal(copy)
        } else {
            append(toChatId, copy)
        }
        openChat(toChatId)
    }

    /// Пересланная копия сообщения: от вашего имени, с пометкой, чьё оно было.
    private func forwardedCopy(_ from: Chat, _ original: Message) -> Message {
        let author = original.forwardedFrom ?? (original.fromMe ? state.me.name : from.shown.name)
        // Пересланный опрос — новый, с чистыми голосами; место — как есть
        let poll = original.poll.map { $0.fresh(id: newId()) }
        var m = Message(
            id: newId(), fromMe: true, text: original.text, time: Self.now(),
            attachments: original.attachments, forwardedFrom: author,
            poll: poll, place: original.place, product: original.product
        )
        m.post = original.post
        return m
    }

    // MARK: - «Личное»

    /// «Личное» есть у каждого: переписка с самим собой (заметки, пересланное себе).
    func ensurePersonal() {
        if state.chats.contains(where: { $0.personal }) { return }
        var chat = Chat(id: personalChatId, peer: state.me, messages: [])
        chat.personal = true
        state.chats.insert(chat, at: 0)
    }

    /// Сообщение — в «Личное»: на этом телефоне сразу, на сервер — через очередь (со всех телефонов).
    private func keepPersonal(_ m: Message) {
        ensurePersonal()
        var msg = personalCopy(m, id: m.id)
        msg.pending = serverMode
        append(personalChatId, msg)
        if serverMode {
            net.queueMessage(personalChatId, msg)
            refreshNetCounters()
            kickNet()
        }
    }

    /// Своё сообщение для «Личного»: от меня, с этим номером.
    private func personalCopy(_ m: Message, id: Int64) -> Message {
        var x = Message(
            id: id, fromMe: true, text: m.text, time: m.time,
            attachments: m.attachments, replyTo: m.replyTo, forwardedFrom: m.forwardedFrom,
            poll: m.poll, place: m.place, product: m.product
        )
        x.story = m.story
        x.post = m.post
        x.call = m.call
        x.shared = m.shared
        x.sentAt = m.sentAt
        x.delivered = m.delivered
        return x
    }

    /// «В Личное» из меню сообщения: копия остаётся у вас, переписка не открывается.
    func saveToPersonal(_ fromChatId: Int, _ messageId: Int64) {
        guard let from = state.chats.first(where: { $0.id == fromChatId }),
              let original = from.messages.first(where: { $0.id == messageId }) else { return }
        keepPersonal(forwardedCopy(from, original))
        state.notice = t("Сохранено в «Личное»")
    }

    /// «В Личное» из меню записи — карточкой.
    func savePostToPersonal(_ postId: Int64) {
        guard let post = state.findPost(postId) else { return }
        ensurePersonal()
        deliverShared(personalChatId, postMessage(post), "")
        var s = state
        s.sharingPostId = nil
        s.repostingPostId = nil
        state = s
    }

    /// Номер «Личного» на сервере: по нему узнаются события живого канала.
    @ObservationIgnored private var personalServerId = 0

    /// «Личное» с сервера: записанное на других телефонах — сюда, удалённое
    /// там — отсюда (в пределах последних сообщений). Свои ещё не ушедшие — остаются.
    @MainActor func syncPersonal() async throws {
        let n = net
        if !serverMode || !n.session.signedIn { return }
        // Что уже было здесь до запроса: новее — пришло, пока шёл запрос, его не трогаем
        let before = state.chats.first { $0.personal }
        let knownBefore: Int64 = before?.messages.map(\.sentAt).max() ?? Int64.min
        personalServerId = try await n.api.personalChatId()
        let page = try await n.api.personalMessages()
        let items: [JSONObject] = page.items
        ensurePersonal()
        let c = ApiCodec(me: state.me)
        let device = n.session.deviceId ?? ""
        guard let chat0 = state.chats.first(where: { $0.personal }) else { return }
        let hasPending = chat0.messages.contains { $0.pending }
        var fresh: [Message] = []
        for o in items {
            // Своё с этого телефона, пока ещё «отправляется», — уже есть здесь
            if hasPending && Json.string(o, "device") == device { continue }
            if let m = c.messageOf(o) { fresh.append(m) }
        }
        let serverTimes = Set(items.map { Json.long($0, "sentAt") })
        let oldest: Int64 = page.complete ? Int64.min : (serverTimes.min() ?? Int64.min)
        let known = Set(chat0.messages.map(\.sentAt).filter { $0 > 0 })
        var added: [Message] = []
        for m in fresh where !known.contains(m.sentAt) {
            var x = personalCopy(m, id: newId())
            x.pending = false
            x.delivered = true
            added.append(x)
        }
        updateChat(personalChatId) { chat in
            let have = Set(chat.messages.map(\.sentAt))
            // Удалили на другом телефоне: ушедшее, в пределах страницы, а на сервере его нет
            let kept: [Message] = chat.messages.filter { m in
                m.sentAt <= 0 || m.sentAt < oldest || m.sentAt > knownBefore || serverTimes.contains(m.sentAt)
            }
            let all: [Message] = kept + added.filter { !have.contains($0.sentAt) }
            chat.messages = all.sorted { AppModel.personalOrder($0) < AppModel.personalOrder($1) }
        }
        for m in added { fetchMessageMedia(personalChatId, m) }
    }

    /// Порядок в «Личном»: по времени сервера; ещё не ушедшие — в конце.
    private static func personalOrder(_ m: Message) -> Int64 { m.sentAt > 0 ? m.sentAt : Int64.max }

    /// События «Личного» с других своих телефонов.
    private func onPersonalEvent(_ ev: RtEvent) {
        switch ev {
        case .newMessage(_, let json):
            // Своё же, отправленное с этого телефона, — уже здесь
            if Json.string(json, "device") == (net.session.deviceId ?? "") { return }
            guard let m = ApiCodec(me: state.me).messageOf(json) else { return }
            ensurePersonal()
            let chat = state.chats.first { $0.personal }
            if m.sentAt > 0, chat?.messages.contains(where: { $0.sentAt == m.sentAt }) == true { return }
            var incoming = personalCopy(m, id: newId())
            incoming.pending = false
            incoming.delivered = true
            append(personalChatId, incoming)
            fetchMessageMedia(personalChatId, incoming)
        case .messageDeleted(_, let sentAt):
            updateChat(personalChatId) { c in
                let gone = Set(c.messages.filter { $0.sentAt == sentAt }.map(\.id))
                c.messages.removeAll { gone.contains($0.id) }
                if let pin = c.pinnedId, gone.contains(pin) { c.pinnedId = nil }
            }
        case .chatCleared:
            updateChat(personalChatId) { c in
                c.messages = []
                c.pinnedId = nil
            }
        default:
            break
        }
    }

    /// Какие сообщения удалены «у всех» — для будущей отправки на сервер.
    @ObservationIgnored private(set) var deletedForEveryone: Set<Int64> = []

    private func append(_ chatId: Int, _ message: Message) {
        guard var chat = state.chats.first(where: { $0.id == chatId }) else { return }
        let reading = state.openChatId == chatId
        // Настройки переписки — на каждое новое сообщение: шифрование и срок жизни
        var stamped = message
        if chat.secret { stamped.secret = true }
        if stamped.expiresAt == nil && chat.disappearMs > 0 {
            stamped.expiresAt = clock().addingTimeInterval(Double(chat.disappearMs) / 1000)
        }
        chat.messages.append(stamped)
        if !message.fromMe && !reading { chat.unread += 1 }
        // Чат с новым сообщением поднимается наверх списка
        state.chats = [chat] + state.chats.filter { $0.id != chatId }
    }

    private func setTyping(_ chatId: Int, _ typing: Bool) {
        state.chats = state.chats.map { chat in
            var c = chat
            if c.id == chatId { c.typing = typing }
            return c
        }
    }

    // MARK: - Группы (переписки)

    /// Новая групповая переписка: название и друзья. Номер выбирает телефон
    /// (случайный, сервер примет или ответит 409) — так группа живёт и без
    /// сети. Ответ — номер переписки; nil — без названия или без участников.
    /// (Не путать с createGroup(name:description:topic:) — группой по интересам.)
    func createGroup(_ title: String, _ memberIds: [Int]) -> Int? {
        let s = state
        let clean = String(title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(ChatGroup.maxTitle))
        var ids: [Int] = []
        for id in memberIds where s.following.contains(id) && !s.blocked.contains(id) && id != s.me.id && !ids.contains(id) {
            ids.append(id)
        }
        if clean.isEmpty || ids.isEmpty { return nil }
        if ids.count + 1 > ChatGroup.maxMembers { return nil }
        let taken = Set(s.chats.map(\.id))
        var id = 1_000_000 + Int.random(in: 0..<1_000_000_000)
        while taken.contains(id) { id = 1_000_000 + Int.random(in: 0..<1_000_000_000) }
        let members: [Int] = [s.me.id] + ids
        let g = ChatGroup(title: clean, memberIds: members, adminIds: [s.me.id], ownerId: s.me.id, hue: Double.random(in: 0..<1))
        let first = systemMessage(tf("Вы создали группу «%s»", clean))
        var chat = Chat(id: id, peer: g.asUser(id), messages: [first])
        chat.group = g
        state.chats.insert(chat, at: 0)
        var body: JSONObject = [:]
        body["id"] = id
        body["title"] = clean
        body["members"] = members
        net.queueCall("POST", "/v1/chats", body: body)
        refreshNetCounters()
        kickNet()
        return id
    }

    /// Служебная строка в переписке: «Вера теперь в группе», «Вы создали группу».
    private func systemMessage(_ text: String) -> Message {
        var m = Message(id: newId(), fromMe: false, text: text, time: Self.now())
        m.authorId = Self.systemAuthor
        m.delivered = true
        return m
    }

    private func updateChatGroup(_ chatId: Int, _ change: (ChatGroup) -> ChatGroup) {
        state.chats = state.chats.map { chat in
            guard chat.id == chatId, let g = chat.group else { return chat }
            var c = chat
            let next = change(g)
            c.group = next
            c.peer = next.asUser(c.id)
            return c
        }
    }

    private func chatGroup(_ chatId: Int) -> ChatGroup? {
        state.chats.first(where: { $0.id == chatId })?.group
    }

    private func isGroupAdmin(_ chatId: Int) -> Bool {
        chatGroup(chatId)?.isAdmin(state.me.id) ?? false
    }

    /// Переименовать группу — только админ.
    func renameGroup(_ chatId: Int, _ title: String) {
        let clean = String(title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(ChatGroup.maxTitle))
        if clean.isEmpty || !isGroupAdmin(chatId) { return }
        updateChatGroup(chatId) { g in
            var x = g
            x.title = clean
            return x
        }
        append(chatId, systemMessage(tf("Новое название: «%s»", clean)))
        let body: JSONObject = ["title": clean]
        net.queueCall("PATCH", "/v1/chats/\(chatId)", body: body, coalesce: "title:\(chatId)")
        refreshNetCounters()
        kickNet()
    }

    /// Добавить друзей в группу — только админ, не больше 200 человек.
    func addGroupMembers(_ chatId: Int, _ userIds: [Int]) {
        guard isGroupAdmin(chatId), let g = chatGroup(chatId) else { return }
        let s = state
        var add: [Int] = []
        for uid in userIds where !g.memberIds.contains(uid) && s.following.contains(uid) && !s.blocked.contains(uid) && !add.contains(uid) {
            add.append(uid)
        }
        let room = max(0, ChatGroup.maxMembers - g.memberIds.count)
        add = Array(add.prefix(room))
        if add.isEmpty { return }
        updateChatGroup(chatId) { old in
            var x = old
            x.memberIds += add
            return x
        }
        for uid in add {
            if let p = Demo.person(uid) { append(chatId, systemMessage(tf("%s теперь в группе", p.firstName))) }
            net.queueCall("PUT", "/v1/chats/\(chatId)/members/\(uid)")
        }
        refreshNetCounters()
        kickNet()
    }

    /// Убрать участника — админ; создателя не убрать.
    func removeGroupMember(_ chatId: Int, _ userId: Int) {
        guard let g = chatGroup(chatId) else { return }
        if !isGroupAdmin(chatId) || userId == g.ownerId || !g.memberIds.contains(userId) { return }
        updateChatGroup(chatId) { old in
            var x = old
            x.memberIds.removeAll { $0 == userId }
            x.adminIds.remove(userId)
            return x
        }
        if let p = Demo.person(userId) { append(chatId, systemMessage(tf("%s больше не в группе", p.firstName))) }
        net.queueCall("DELETE", "/v1/chats/\(chatId)/members/\(userId)")
        refreshNetCounters()
        kickNet()
    }

    /// Сделать админом или снять — только создатель.
    func setGroupAdmin(_ chatId: Int, _ userId: Int, _ admin: Bool) {
        guard let g = chatGroup(chatId) else { return }
        if g.ownerId != state.me.id || userId == g.ownerId || !g.memberIds.contains(userId) { return }
        updateChatGroup(chatId) { old in
            var x = old
            if admin {
                x.adminIds.insert(userId)
            } else {
                x.adminIds.remove(userId)
            }
            return x
        }
        let method = admin ? "PUT" : "DELETE"
        net.queueCall(method, "/v1/chats/\(chatId)/admins/\(userId)")
        refreshNetCounters()
        kickNet()
    }

    /// Выйти из группы: переписка уходит из списка.
    func leaveGroup(_ chatId: Int) {
        guard chatGroup(chatId) != nil else { return }
        let meId = state.me.id
        state.chats.removeAll { $0.id == chatId }
        if state.openChatId == chatId { state.openChatId = nil }
        net.queueCall("DELETE", "/v1/chats/\(chatId)/members/\(meId)")
        refreshNetCounters()
        kickNet()
    }

    // MARK: - Живой канал

    /// Когда последний раз сказали «печатаю» в переписке (мс).
    @ObservationIgnored private var typingSentAt: [Int: Int64] = [:]

    /// Печатаю в переписке: собеседникам — «печатает…» (не чаще раза в 3 секунды).
    func typing(_ chatId: Int) {
        if chatId == personalChatId { return }
        let now = nowMs()
        let last: Int64 = typingSentAt[chatId] ?? 0
        if now - last < 3_000 { return }
        typingSentAt[chatId] = now
        net.realtime.send(.typing(chatId: chatId, userId: state.me.id, on: true))
    }

    /// Открыл переписку — «прочитано» до последнего пришедшего.
    private func sendRead(_ chatId: Int) {
        guard let chat = state.chats.first(where: { $0.id == chatId }) else { return }
        // Запрос ещё не принят — человек не должен знать, что прочитали; в «Личном» читать некому
        if chat.request || chat.personal { return }
        let times: [Int64] = chat.messages.filter { !$0.fromMe }.map(\.sentAt)
        let upTo: Int64 = times.max() ?? 0
        if upTo <= 0 { return }
        let meId = state.me.id
        if net.realtime.connected {
            net.realtime.send(.read(chatId: chatId, userId: meId, upTo: upTo))
        } else {
            let body: JSONObject = ["upTo": upTo]
            net.queueCall("POST", "/v1/chats/\(chatId)/read", body: body, coalesce: "read:\(chatId)")
            refreshNetCounters()
        }
    }

    /// Событие живого канала: сообщение, «печатает», «прочитано», состав группы.
    func onRealtime(_ ev: RtEvent) {
        // «Личное» — свои телефоны: отдельно (своё сообщение обычной переписке не нужно)
        if personalServerId != 0 && ev.chatId == personalServerId {
            onPersonalEvent(ev)
            return
        }
        // Свой номер на сервере — это «я»
        switch ev {
        case .newMessage(let chatId, let message):
            receiveMessage(chatId, message)
        case .typing(let chatId, let rawId, let on):
            let userId = Directory.local(rawId)
            if userId == state.me.id { return }
            updateChat(chatId) { c in
                if on {
                    _ = c.typingIds.insert(userId)
                } else {
                    _ = c.typingIds.remove(userId)
                }
            }
        case .read(let chatId, let rawId, let upTo):
            markReadBy(chatId, Directory.local(rawId), upTo)
        case .groupChanged(let chatId, let title, let rawMembers, let rawAdmins):
            let memberIds: [Int] = rawMembers.map { Directory.local($0) }
            let adminIds: [Int] = rawAdmins.map { Directory.local($0) }
            applyGroupChange(chatId, title, memberIds, adminIds)
        case .follow(let rawId, let followState):
            onFollowEvent(Directory.local(rawId), followState)
        case .newComment(let postId, let json):
            receiveComment(postId, json)
        case .messageDeleted, .chatCleared:
            break
        case .communityChat(let communityId, let message, let deleted):
            onRoomEvent(communityId, message, deleted)
        }
    }

    /// Комментарий к моей записи по живому каналу.
    private func receiveComment(_ postId: Int64, _ json: JSONObject) {
        let s = state
        guard let c = ApiCodec(me: s.me).commentOf(json) else { return }
        if s.blocked.contains(c.author.id) { return }
        let post = s.findPost(postId)
        if let post, !post.commentList.contains(where: { $0.id == c.id }) {
            updatePosts(postId) { p in
                p.comments += 1
                p.commentList.append(c)
            }
            if !c.media.isEmpty {
                Task { @MainActor [weak self] in await self?.fetchCommentMedia(postId, [c]) }
            }
        }
        peopleChanged()
        if let post {
            notify(Nudges.commented(c.author, post, c.text))
        } else {
            notify(Nudges.commentedOn(c.author, postId: postId, text: c.text))
        }
    }

    /// Подписка по живому каналу: заявка ко мне, новый подписчик, мою заявку приняли.
    private func onFollowEvent(_ uid: Int, _ followState: String) {
        if state.blocked.contains(uid) { return }
        let n = net
        Task { @MainActor [weak self] in
            // Кто это — спросить у сервера, если ещё не знаем
            if Demo.person(uid) == nil { _ = try? await n.api.user(uid) }
            guard let self, let person = Demo.person(uid) else { return }
            self.peopleChanged()
            switch followState {
            case "request":
                self.state.followRequests.removeAll { $0 == uid }
                self.state.followRequests.append(uid)
                self.notify(Nudges.followRequest(person, common: []))
            case "follow":
                self.notify(Nudges.newFollower(person))
            case "accepted":
                self.state.sentRequests.insert(uid)
                self.acceptSentRequest(uid)
                await self.refreshFeedNow()
            default:
                break
            }
        }
    }

    /// Чужое сообщение с сервера — со своим номером на этом телефоне, дошедшее.
    private func receivedCopy(_ m: Message) -> Message {
        var incoming = Message(
            id: newId(), fromMe: false, text: m.text, time: m.time,
            attachments: m.attachments, replyTo: m.replyTo, forwardedFrom: m.forwardedFrom,
            poll: m.poll, place: m.place, product: m.product
        )
        incoming.story = m.story
        incoming.post = m.post
        incoming.call = m.call
        incoming.shared = m.shared
        incoming.authorId = m.authorId
        incoming.delivered = true
        incoming.sentAt = m.sentAt
        return incoming
    }

    /// Пришло сообщение: в свою переписку, от нового человека — в переписки
    /// (друг) или в «Запросы» (не друг); «Никто не может писать» — не приходит.
    private func receiveMessage(_ evChatId: Int, _ json: JSONObject) {
        let s = state
        guard let m = ApiCodec(me: s.me).messageOf(json) else { return }
        let author = m.authorId
        if author == s.me.id || s.blocked.contains(author) { return }
        let incoming = receivedCopy(m)
        let byId: Chat? = s.chats.first(where: { $0.id == evChatId })
        let byPeer: Chat? = s.chats.first(where: { !$0.isGroup && $0.peer.id == author })
        let known: Chat? = byId ?? byPeer
        let chatId: Int
        if let known {
            chatId = known.id
        } else {
            guard let person = Demo.person(author) else { return }
            let friend = s.following.contains(author)
            switch s.privacy.messages {
            case .nobody: return
            case .following: if !friend { return }
            case .everyone: break
            }
            var chat = Chat(id: evChatId, peer: person, messages: [])
            chat.request = !friend
            state.chats.insert(chat, at: 0)
            chatId = evChatId
        }
        peopleChanged()
        let opened = openIncoming(chatId, incoming)
        append(chatId, opened)
        fetchMessageMedia(chatId, opened)
        // Пришло — значит, больше не печатает
        updateChat(chatId) { c in
            _ = c.typingIds.remove(author)
        }
        guard let chat = state.chats.first(where: { $0.id == chatId }) else { return }
        if state.openChatId == chatId {
            sendRead(chatId)
        } else if !chat.muted && !chat.request {
            let shown = chat.secret ? t("Новое сообщение") : opened.text
            notify(Nudges.message(Demo.person(author) ?? chat.peer, shown, chatId: chatId))
        }
    }

    /// Собеседник (участник группы) прочитал всё до upTo — ✓✓ у своих сообщений.
    private func markReadBy(_ chatId: Int, _ userId: Int, _ upTo: Int64) {
        updateChat(chatId) { c in
            c.messages = c.messages.map { (m: Message) -> Message in
                guard m.fromMe, m.sentAt >= 1, m.sentAt <= upTo, !m.readBy.contains(userId) else { return m }
                var x = m
                x.readBy.append(userId)
                return x
            }
        }
    }

    private func applyGroupChange(_ chatId: Int, _ title: String, _ memberIds: [Int], _ adminIds: [Int]) {
        let meId = state.me.id
        if !memberIds.isEmpty && !memberIds.contains(meId) {
            // Нас убрали из группы
            state.chats.removeAll { $0.id == chatId && $0.isGroup }
            if state.openChatId == chatId { state.openChatId = nil }
            return
        }
        updateChatGroup(chatId) { g in
            var x = g
            if !title.isEmpty { x.title = title }
            if !memberIds.isEmpty { x.memberIds = memberIds }
            if !adminIds.isEmpty { x.adminIds = Set(adminIds) }
            return x
        }
    }

    /// Демо: выдать созревшие события живого канала (в приложении — раз в секунду).
    @discardableResult
    func tickRealtime() -> Int {
        guard let demo = net.realtime as? DemoRealtime else { return 0 }
        return demo.tick()
    }

    /// Подключить живой канал и рассказать демо-серверу, кто в каких переписках.
    private func connectRealtime() {
        let n = net
        if let d = n.demo {
            let meId = state.me.id
            for c in state.chats {
                let ids: [Int] = c.group?.memberIds ?? [meId, c.peer.id]
                d.registerChat(c.id, ids)
            }
        }
        // Демо выдаёт события в главном потоке (tick); настоящий канал — со своего
        let direct = n.realtime is DemoRealtime
        n.realtime.connect { [weak self] ev in
            if direct {
                self?.onRealtime(ev)
            } else {
                DispatchQueue.main.async { self?.onRealtime(ev) }
            }
        }
    }

    // MARK: - Запросы на переписку

    /// Принять: переписка переезжает к остальным, человек видит «прочитано».
    func acceptRequest(_ chatId: Int) {
        updateChat(chatId) { $0.request = false }
        net.queueCall("POST", "/v1/chats/\(chatId)/accept")
        sendRead(chatId)
        refreshNetCounters()
        kickNet()
    }

    /// Удалить запрос: человек не узнает.
    func deleteRequest(_ chatId: Int) {
        state.chats.removeAll { $0.id == chatId && $0.request }
        if state.openChatId == chatId { state.openChatId = nil }
    }

    /// Удалить запрос и заблокировать написавшего.
    func blockRequest(_ chatId: Int) {
        guard let chat = state.chats.first(where: { $0.id == chatId }) else { return }
        deleteRequest(chatId)
        block(chat.peer.id)
    }

    // MARK: - Модерация

    @ObservationIgnored private let commentLimiter = RateLimiter(maxEvents: 10, windowMs: 60_000)
    @ObservationIgnored private let messageLimiter = RateLimiter(maxEvents: 30, windowMs: 60_000)
    @ObservationIgnored private let postLimiter = RateLimiter(maxEvents: 10, windowMs: 10 * 60_000)

    /// Скрытое слово: комментарии и сообщения с ним сворачиваются (на всех своих телефонах).
    func addHiddenWord(_ word: String) {
        state.privacy.hiddenWords = Moderation.addWord(state.privacy.hiddenWords, word)
        pushProfile()
    }

    func removeHiddenWord(_ word: String) {
        state.privacy.hiddenWords.removeAll { $0 == word }
        pushProfile()
    }

    /// Выключить или включить комментарии к своей записи.
    func toggleComments(_ postId: Int64) {
        let meId = state.me.id
        var off = false
        var found = false
        state.posts = state.posts.map { (p: Post) -> Post in
            guard p.id == postId && p.author.id == meId else { return p }
            var x = p
            x.commentsOff.toggle()
            off = x.commentsOff
            found = true
            return x
        }
        guard found, let post = state.posts.first(where: { $0.id == postId }) else { return }
        // Ещё не ушедшая запись уйдёт уже с нужным значением
        if post.outboxKey.isEmpty {
            let body: JSONObject = ["commentsOff": off]
            net.queueCall("PATCH", "/v1/posts/\(postId)", body: body, coalesce: "comments:\(postId)")
        }
        refreshNetCounters()
        kickNet()
    }

    func dismissNotice() {
        state.notice = nil
    }

    private func tooOften() {
        state.notice = t("Слишком часто — подождите минуту")
    }

    // MARK: - Вход на сервер и устройства

    /// Имя этого телефона для списка устройств («iPhone») — ставит MemoryApp.
    @ObservationIgnored var deviceName: String = "iPhone"

    /// Подходит ли пароль Memory (проверка на телефоне; задаёт MemoryApp).
    @ObservationIgnored var passwordCheck: (String) -> Bool = { _ in true }

    /// Идёт вход с плашки «Войдите на сервер».
    @ObservationIgnored private var serverSignIn: Task<Void, Never>?
    /// Пароль, с которым сервер ответил «нужен код»: только в памяти, пока не введут код.
    @ObservationIgnored private var secondFactorPassword: String?

    /// Плашка «Войдите на сервер»: пароль спрашивается один раз (телефон хранит
    /// только его отпечаток). Неверный пароль на сервер не уходит — иначе
    /// сервер завёл бы аккаунт с ним.
    func signInToServer(_ typed: String, code: String? = nil) {
        if serverSignIn != nil { return }
        // Второй шаг двухфакторного входа: пароль уже проверен — хватит кода
        let password = typed.isEmpty ? (secondFactorPassword ?? "") : typed
        let check = passwordCheck
        serverSignIn = Task { @MainActor [weak self] in
            defer { self?.serverSignIn = nil }
            // Проверка пароля нарочно медленная (PBKDF2) — не в главном потоке
            var ok = false
            if !password.isEmpty {
                ok = await Task.detached(priority: .userInitiated) { check(password) }.value
            }
            guard let self else { return }
            if !ok {
                self.state.notice = t("Пароль не подходит")
                return
            }
            self.net.session.clear()
            await self.startSessionNow(login: self.state.me.handle, password: password, fresh: false, code: code)
            if self.state.twoFactorNeeded { return }
            if self.state.signedOut || !self.net.session.signedIn {
                self.state.notice = t("Не получилось — проверьте сеть")
                return
            }
            self.state.notice = t("Готово — вы на сервере")
            await self.refreshFeedNow()
        }
    }

    /// Удалить аккаунт и на сервере (до удаления на телефоне). nil — можно
    /// удалять дальше; иначе текст ошибки (нет связи — ничего не удаляем).
    @MainActor func deleteOnServer(_ password: String) async -> String? {
        if !serverMode { return nil }
        let n = net
        let offline = t("Нет связи с сервером — аккаунт не удалён. Попробуйте позже.")
        if !n.session.signedIn {
            do {
                try await n.signIn(login: state.me.handle, password: password, device: deviceName, platform: "ios")
            } catch {
                let e = NetError.of(error)
                // Войти нельзя: такого аккаунта на сервере нет (заведён до сервера и туда не попал) — удалять там нечего
                if e.kind == .auth { return nil }
                if e.code == 403 {
                    return t("Аккаунт заблокирован модератором — напишите в поддержку, чтобы удалить его на сервере.")
                }
                return offline
            }
        }
        do {
            try await n.api.deleteMe(password)
            n.session.clear()
            return nil
        } catch {
            // Сервер ответил, но пароль у него другой — ничего не удаляем, иначе аккаунт остался бы на сервере
            if NetError.of(error).code == 403 {
                return t("Пароль на сервере другой — аккаунт не удалён. Войдите на сервер и повторите.")
            }
            return offline
        }
    }

    /// Сменить пароль и на сервере (до смены на телефоне). nil — можно менять дальше.
    @MainActor func changeServerPassword(_ current: String, _ new: String) async -> String? {
        if !serverMode { return nil }
        let n = net
        let offline = t("Нет связи с сервером — пароль не сменён. Попробуйте позже.")
        if !n.session.signedIn {
            do {
                try await n.signIn(login: state.me.handle, password: current, device: deviceName, platform: "ios")
            } catch {
                let e = NetError.of(error)
                // Аккаунта на сервере нет — меняем только на телефоне
                if e.kind == .auth || e.code == 403 { return nil }
                return offline
            }
        }
        do {
            try await n.api.changePassword(current: current, new: new)
            return nil
        } catch {
            if NetError.of(error).code == 403 {
                return t("Пароль на сервере другой — пароль не сменён. Войдите на сервер и повторите.")
            }
            return offline
        }
    }

    /// Войти на сервер (если ещё не вошли) и сверить профиль. fresh — на
    /// этом телефоне аккаунт новый: берём профиль с сервера, иначе — шлём свой.
    func startSession(login: String, password: String?, fresh: Bool) {
        if !demoReplies { return }
        Task { @MainActor [weak self] in
            await self?.startSessionNow(login: login, password: password, fresh: fresh)
        }
    }

    @MainActor func startSessionNow(login: String, password: String?, fresh: Bool, code: String? = nil) async {
        let n = net
        // Вторая попытка — если сохранённые токены сервер уже не знает
        // (демо-сервер новый при каждом запуске, вышли на другом устройстве)
        for attempt in 0..<2 {
            if !n.session.signedIn {
                let entered = await signInOrRegister(n, login: login, password: password, code: code)
                if !entered { return }
                // Что ждало входа — отправить сразу; живой канал — с новым токеном в onSignedIn
                n.retryAuth()
                kickNet()
            }
            // Свой номер — сразу: даже если профиль дальше не придёт, свои записи останутся своими
            let serverId = n.session.userId
            if serverId > 0 { Directory.selfId = serverId }
            state.signedOut = false
            let remote: ProfileSync?
            do {
                remote = try await n.api.profile()
            } catch {
                let e = NetError.of(error)
                // Сохранённые токены сервер не знает (демо-сервер новый при каждом
                // запуске, настоящий — вышли с этого телефона на другом): войти ещё раз
                if e.kind == .auth && attempt == 0 {
                    n.session.clear()
                    continue
                }
                // Нет сети или сервер занят: профиль сверим в другой раз, остальное — сейчас
                await onSignedIn()
                return
            }
            if let remote, fresh {
                applyProfile(remote.json)
            } else {
                pushProfile()
            }
            await onSignedIn()
            return
        }
    }

    /// Войти; настоящий сервер этот аккаунт ещё не знает (заведён на
    /// телефоне) — завести там. false — не вышло.
    @MainActor private func signInOrRegister(_ n: Net, login: String, password: String?, code: String? = nil) async -> Bool {
        let secret: String = password ?? ""
        do {
            try await n.signIn(login: login, password: secret, device: deviceName, platform: "ios", code: code)
            secondFactorPassword = nil
            // Вошли: карточку входа убрать сразу — даже если профиль дальше не придёт
            state.twoFactorNeeded = false
            state.signedOut = false
            return true
        } catch {
            let e = NetError.of(error)
            // Двухфакторный вход: пароль верный, нужен код. Заводить аккаунт заново
            // нельзя (он есть) — спросим код в карточке входа; пароль подождёт в памяти
            if e.secondFactor {
                secondFactorPassword = password
                state.signedOut = true
                state.twoFactorNeeded = true
                if let code, !code.isEmpty { state.notice = t("Код не подходит") }
                return false
            }
            if e.kind == .auth && !secret.isEmpty {
                let name = state.me.name
                let made: Void? = try? await n.api.register(login: login, password: secret, name: name, device: deviceName, platform: "ios")
                if made != nil { return true }
            }
            if e.kind == .auth || e.kind == .client { state.signedOut = true }
            return false
        }
    }

    /// Вошли: свой номер на сервере, живой канал — с новым токеном, свой
    /// открытый ключ — на сервер, переписки — сверить (пришедшее без нас).
    @MainActor private func onSignedIn() async {
        let n = net
        let serverId = n.session.userId
        if serverId > 0 { Directory.selfId = serverId }
        n.realtime.reconnect()
        let publicKey: String = Data(myKeys().publicKey).base64EncodedString()
        let body: JSONObject = ["publicKey": publicKey]
        n.queueCall("PUT", "/v1/me/key", body: body, coalesce: "key")
        refreshNetCounters()
        kickNet()
        if n.demo == nil {
            try? await syncChats()
            try? await syncPersonal()
            try? await syncFollows()
            try? await syncCapsules()
            try? await syncMoments()
            try? await syncStories()
            if (try? await syncMyHighlights()) != nil { pushHighlights() }
            try? await syncCommunities()
            try? await syncPrisms()
            await refreshExplore()
        }
        if let token = pushToken { setPushToken(token) }
        peopleChanged()
    }

    /// Токен пушей этого телефона; сервер шлёт на него, когда приложение закрыто.
    /// На iPhone пока не подключён (APNs — потом): функция — для паритета с Android.
    @ObservationIgnored private var pushToken: String?

    func setPushToken(_ token: String?) {
        guard let token, !token.isEmpty else { return }
        pushToken = token
        if !serverMode || !net.session.signedIn { return }
        let body: JSONObject = ["token": token]
        net.queueCall("PUT", "/v1/devices/current/push", body: body, coalesce: "push")
        kickNet()
    }

    /// Переписки с сервера: новые (кто-то написал, пока телефон был выключен;
    /// позвали в группу) — добавить; в известных — дописать пропущенные
    /// сообщения собеседников.
    @MainActor func syncChats() async throws {
        let n = net
        let items: [JSONObject] = try await n.api.chats()
        for o in items {
            let chatId = Json.int(o, "id")
            if chatId == 0 { continue }
            // «Личное» — своё, его сверяет syncPersonal
            if Json.string(o, "kind") == "self" {
                personalServerId = chatId
                continue
            }
            if !state.chats.contains(where: { $0.id == chatId }) {
                guard let chat = await serverChat(n, o, chatId) else { continue }
                state.chats.insert(chat, at: 0)
            }
            await appendMissed(n, chatId)
        }
        peopleChanged()
    }

    /// Новая переписка с сервера: группа или личная (не друг — «Запросы»).
    @MainActor private func serverChat(_ n: Net, _ o: JSONObject, _ chatId: Int) async -> Chat? {
        let members: [Int] = Json.ints(o, "members").map { Directory.local($0) }
        if Json.string(o, "kind") == "group" {
            let admins: [Int] = Json.ints(o, "admins").map { Directory.local($0) }
            for id in members where Demo.person(id) == nil {
                _ = try? await n.api.user(id)
            }
            let owner = Directory.local(Json.int(o, "owner"))
            let hue = Double.random(in: 0..<1)
            let g = ChatGroup(title: Json.string(o, "title"), memberIds: members, adminIds: Set(admins), ownerId: owner, hue: hue)
            var chat = Chat(id: chatId, peer: g.asUser(chatId), messages: [])
            chat.group = g
            return chat
        }
        guard let person = Directory.remember(Json.object(o, "user")) else { return nil }
        if state.blocked.contains(person.id) { return nil }
        var chat = Chat(id: chatId, peer: person, messages: [])
        chat.request = !Json.bool(o, "accepted", true)
        return chat
    }

    /// Пропущенное: сообщения собеседников новее последнего известного.
    @MainActor private func appendMissed(_ n: Net, _ chatId: Int) async {
        guard let known = state.chats.first(where: { $0.id == chatId }) else { return }
        let theirs: [Int64] = known.messages.filter { !$0.fromMe }.map { $0.sentAt }
        let last: Int64 = theirs.max() ?? 0
        guard let page = try? await n.api.messages(chatId, nil) else { return }
        let blocked = state.blocked
        let fresh: [Message] = page.items.filter { !$0.fromMe && $0.sentAt > last && !blocked.contains($0.authorId) }
        let sorted: [Message] = fresh.sorted { $0.sentAt < $1.sentAt }
        for m in sorted {
            let incoming = openIncoming(chatId, receivedCopy(m))
            append(chatId, incoming)
            fetchMessageMedia(chatId, incoming)
        }
    }

    /// Свой профиль и приватность — на сервер (для других своих телефонов).
    private func pushProfile() {
        let me = state.me
        var o: JSONObject = [:]
        o["name"] = me.name
        o["bio"] = me.bio
        o["city"] = me.city
        o["birthday"] = me.birthday
        o["website"] = me.website
        o["interests"] = me.interests
        o["privacy"] = ApiCodec(me: me).privacyJson(state.privacy)
        net.queueCall("PUT", "/v1/me", body: o, coalesce: "me")
        refreshNetCounters()
        kickNet()
    }

    /// Профиль с сервера — на новый телефон.
    private func applyProfile(_ o: JSONObject) {
        var me = state.me
        func str(_ key: String, _ fallback: String) -> String {
            let v = Json.string(o, key)
            return v.isEmpty ? fallback : v
        }
        me.name = str("name", me.name)
        me.bio = str("bio", me.bio)
        me.city = str("city", me.city)
        me.birthday = str("birthday", me.birthday)
        me.website = str("website", me.website)
        if o["interests"] is [Any] { me.interests = Json.strings(o, "interests") }
        let codec = ApiCodec(me: me)
        let privacy: Privacy = Json.object(o, "privacy").map { codec.privacyOf($0) } ?? state.privacy
        applyMe(me)
        state.privacy = privacy
    }

    // MARK: - Двухфакторный вход

    private func twoFactorError(_ e: NetError, password: Bool) -> String {
        if e.code == 429 { return t("Слишком много попыток — подождите 15 минут") }
        if e.code == 403 { return password ? t("Пароль или код не подходит") : t("Код не подходит — проверьте время на телефоне") }
        if e.kind == .offline { return t("Нет сети — попробуйте позже") }
        return t("Не получилось — проверьте сеть")
    }

    /// Шаг настройки: занято → работа → новое состояние или понятная ошибка.
    @MainActor private func twoFactorStep(password: Bool = true, _ work: (TwoFactorUi) async throws -> TwoFactorUi) async {
        var now = state.twoFactor ?? TwoFactorUi()
        now.busy = true
        now.error = nil
        state.twoFactor = now
        var next: TwoFactorUi
        do {
            next = try await work(now)
        } catch {
            let e = NetError.of(error)
            if e.kind == .auth && e.code == 401 { state.signedOut = true }
            next = now
            next.error = twoFactorError(e, password: password)
        }
        next.busy = false
        state.twoFactor = next
    }

    private func launch(_ job: @escaping @MainActor (AppModel) async -> Void) {
        if !demoReplies { return }
        Task { @MainActor [weak self] in
            guard let self else { return }
            await job(self)
        }
    }

    /// Узнать у сервера, включён ли (при открытии «Безопасности»).
    func loadTwoFactor() { launch { await $0.loadTwoFactorNow() } }

    @MainActor func loadTwoFactorNow() async {
        let api = net.api
        await twoFactorStep { ui in
            let st = try await api.twoFactorStatus()
            var x = ui
            x.enabled = st.enabled
            x.recoveryLeft = st.recoveryLeft
            return x
        }
    }

    /// Шаг 1: по паролю — секрет для приложения-аутентификатора.
    func startTwoFactor(_ password: String) { launch { await $0.startTwoFactorNow(password) } }

    @MainActor func startTwoFactorNow(_ password: String) async {
        let api = net.api
        await twoFactorStep { ui in
            let (secret, uri) = try await api.twoFactorSetup(password: password)
            var x = ui
            x.setupSecret = secret
            x.setupUri = uri
            return x
        }
    }

    /// Шаг 2: код из приложения — включено; резервные коды показать один раз.
    func confirmTwoFactor(_ code: String) { launch { await $0.confirmTwoFactorNow(code) } }

    @MainActor func confirmTwoFactorNow(_ code: String) async {
        let api = net.api
        await twoFactorStep(password: false) { ui in
            let recovery = try await api.twoFactorEnable(code: code)
            var x = ui
            x.enabled = true
            x.recoveryLeft = recovery.count
            x.setupSecret = ""
            x.setupUri = ""
            x.recovery = recovery
            return x
        }
    }

    func disableTwoFactor(_ password: String, code: String) {
        let api = net.api
        launch { m in await m.twoFactorStep { _ in
            try await api.twoFactorDisable(password: password, code: code)
            return TwoFactorUi()
        } }
    }

    func newRecoveryCodes(_ password: String, code: String) {
        let api = net.api
        launch { m in await m.twoFactorStep { ui in
            let recovery = try await api.twoFactorRecovery(password: password, code: code)
            var x = ui
            x.recoveryLeft = recovery.count
            x.recovery = recovery
            return x
        } }
    }

    /// Резервные коды сохранили — убрать с экрана.
    func dismissRecoveryCodes() { state.twoFactor?.recovery = [] }

    /// Передумали настраивать — секрет с экрана убрать (без кода на сервере он не включится).
    func cancelTwoFactorSetup() {
        state.twoFactor?.setupSecret = ""
        state.twoFactor?.setupUri = ""
        state.twoFactor?.error = nil
    }

    func loadDevices() {
        if !demoReplies { return }
        Task { @MainActor [weak self] in
            await self?.loadDevicesNow()
        }
    }

    /// Устройства: это — первым, остальные — кто был в сети недавно.
    @MainActor func loadDevicesNow() async {
        do {
            let list = try await net.api.devices()
            state.devices = list.sorted { a, b in
                if a.current != b.current { return a.current }
                return a.lastSeen > b.lastSeen
            }
        } catch {
            let e = NetError.of(error)
            if e.kind == .offline {
                state.notice = t("Нет сети — список устройств загрузится позже")
            } else {
                state.notice = t("Не удалось загрузить устройства")
            }
            if e.kind == .auth { state.signedOut = true }
        }
    }

    func revokeDevice(_ id: String) {
        if !demoReplies { return }
        Task { @MainActor [weak self] in
            await self?.revokeDeviceNow(id)
        }
    }

    @MainActor func revokeDeviceNow(_ id: String) async {
        do {
            try await net.api.revokeDevice(id)
        } catch {
            state.notice = t("Не получилось — проверьте сеть")
        }
        await loadDevicesNow()
    }

    func revokeOtherDevices() {
        if !demoReplies { return }
        Task { @MainActor [weak self] in
            await self?.revokeOtherDevicesNow()
        }
    }

    @MainActor func revokeOtherDevicesNow() async {
        do {
            try await net.api.revokeOtherDevices()
        } catch {
            state.notice = t("Не получилось — проверьте сеть")
        }
        await loadDevicesNow()
    }

    // MARK: - Фоновая отправка

    /// Пока приложение было закрыто, очередь могла уйти в фоне (BackgroundNet).
    /// Сверить: записи, которых в очереди уже нет, — отправлены; сообщения
    /// переписок без очереди — тоже.
    private func reconcileOutbox() {
        adoptServerIds()
        let ops = net.outbox.all()
        let keys = Set(ops.map(\.key))
        var chatsWithOps = Set<Int>()
        for op in ops where op.kind == .sendMessage { chatsWithOps.insert(Int(op.target)) }
        let stalePosts = state.posts.contains { !$0.outboxKey.isEmpty && !keys.contains($0.outboxKey) }
        if stalePosts {
            state.posts = state.posts.map { (p: Post) -> Post in
                guard !p.outboxKey.isEmpty, !keys.contains(p.outboxKey) else { return p }
                var x = p
                x.outboxKey = ""
                return x
            }
        }
        let stalePrisms = state.prisms.contains { !$0.outboxKey.isEmpty && !keys.contains($0.outboxKey) }
        if stalePrisms {
            state.prisms = state.prisms.map { (p: Prism) -> Prism in
                guard !p.outboxKey.isEmpty, !keys.contains(p.outboxKey) else { return p }
                var x = p
                x.outboxKey = ""
                return x
            }
        }
        let staleGroups = state.groups.contains { g in g.posts.contains { !$0.outboxKey.isEmpty && !keys.contains($0.outboxKey) } }
        if staleGroups {
            state.groups = state.groups.map { (g: MemoryGroup) -> MemoryGroup in
                var x = g
                x.posts = g.posts.map { (p: Post) -> Post in
                    guard !p.outboxKey.isEmpty, !keys.contains(p.outboxKey) else { return p }
                    var y = p
                    y.outboxKey = ""
                    return y
                }
                return x
            }
        }
        let staleChats = state.chats.contains { c in !chatsWithOps.contains(c.id) && c.messages.contains(where: \.pending) }
        if staleChats {
            state.chats = state.chats.map { (c: Chat) -> Chat in
                if chatsWithOps.contains(c.id) || !c.messages.contains(where: \.pending) { return c }
                var x = c
                x.messages = c.messages.map { (m: Message) -> Message in
                    guard m.pending else { return m }
                    var y = m
                    y.pending = false
                    y.delivered = true
                    return y
                }
                return x
            }
        }
    }

    /// Свернули приложение — дослать, что осталось (beginBackgroundTask):
    /// проходы отправки, пока очередь не опустеет, нет сети или не кончилось
    /// время. Ответ — всё ли ушло.
    @MainActor func drainNet(maxRounds: Int = 40) async -> Bool {
        for _ in 0..<maxRounds {
            if Task.isCancelled { return false }
            if !net.busy { return true }
            if state.netStatus == .offline || state.signedOut { return false }
            // Всё на паузе после ошибок — подождать ближайшего повтора, но недолго
            let wait: Int64 = net.nextAttemptAt() - nowMs()
            if wait > 20_000 { return false }
            if wait > 0 { try? await Task.sleep(nanoseconds: UInt64(wait) * 1_000_000) }
            await pumpNet()
            if state.netStatus == .serverDown { return false }
        }
        return !net.busy
    }

    // MARK: - Сеть

    /// Всё сетевое: API, очередь отправки, загрузки, кэш. Пока аккаунт не
    /// открыт (и в тестах) — встроенный демо-сервер и кэш в памяти;
    /// MemoryApp подставляет сеть аккаунта (NetSetup.forAccount).
    @ObservationIgnored private(set) var net: Net = Net.demo(clock: { 0 }, me: { Demo.me })
    @ObservationIgnored private var feedPager: Pager<Post>?
    @ObservationIgnored private var netTask: Task<Void, Never>?
    /// Демо: раз в секунду выдаёт события живого канала.
    @ObservationIgnored private var tickTask: Task<Void, Never>?
    @ObservationIgnored private let netKick = NetKicker()
    /// Есть ли сеть у телефона (NetMonitor).
    @ObservationIgnored private var deviceOnline = true
    /// Сжатая копия файла больше не нужна (в приложении — MediaCompressor.cleanup).
    @ObservationIgnored var uploadCleanup: (UploadJob) -> Void = { _ in }

    /// Часы модели в мс — для сети.
    private func nowMs() -> Int64 { Json.ms(clock()) }

    private func makeDemoNet() -> Net {
        let clock = self.clock
        let ms: () -> Int64 = { Json.ms(clock()) }
        return Net.demo(clock: ms, me: { [weak self] in self?.state.me ?? Demo.me })
    }

    /// Подключить сеть аккаунта: сохранённая лента — сразу, без сети.
    func attachNet(_ n: Net) {
        // Прежний живой канал больше не нужен
        if net !== n { net.realtime.close() }
        net = n
        // Свой номер на сервере — до того, как читать кэш: записи с ним — мои
        Directory.selfId = n.session.userId
        let pager = n.feedPager()
        pager.restore()
        feedPager = pager
        explorePager = n.explorePager()
        state.serverMode = n.demo == nil
        // С сервером — мгновения его, не демо
        if n.demo == nil { state.moments = [] }
        publishFeed()
        // Пока приложение было закрыто, очередь могла уйти в фоне
        reconcileOutbox()
        connectRealtime()
        refreshNetCounters()
        applyOnline()
    }

    /// Отключить (выход из аккаунта): назад к демо в памяти.
    private func detachNet() {
        netTask?.cancel()
        netTask = nil
        tickTask?.cancel()
        tickTask = nil
        netKick.kick()
        net.realtime.close()
        // Люди прежнего аккаунта новому не достаются; свои он загрузит в restore()
        Directory.selfId = 0
        Directory.clear()
        net = makeDemoNet()
        feedPager = net.feedPager()
        explorePager = net.explorePager()
        serverStoryIds.removeAll()
        highlightsPulled = false
        deletedHighlights.removeAll()
        state.serverMode = false
        connectRealtime()
    }

    private func publishFeed() {
        guard let p = feedPager?.state else { return }
        let paging = FeedPaging(loading: p.loading, end: p.end, fromCache: p.fromCache, cachedAt: p.cachedAt, error: p.error?.kind)
        let items: [Post] = withLocalMedia(p.items)
        state.olderFeed = items
        state.peopleVersion = Directory.version
        state.feedPaging = paging
        noticeSeriesParts()
    }

    /// Какие файлы с сервера уже качаются — чтобы не дважды.
    @ObservationIgnored private var fetchingMedia: Set<String> = []

    /// Фото и видео чужих записей лежат на сервере: показываем скачанную
    /// копию, а чего ещё нет — качаем и потом перерисовываем ленту.
    private func withLocalMedia(_ posts: [Post]) -> [Post] {
        let n = net
        return posts.map { (p: Post) -> Post in
            if !p.media.contains(where: { n.isRemote($0.fileName) }) { return p }
            var out = p
            out.media = p.media.map { localCopy($0) }
            return out
        }
    }

    /// Скачанная копия файла с сервера, если она уже есть; нет — как было.
    private func downloadedCopy(_ a: Attachment) -> Attachment {
        let n = net
        if !n.isRemote(a.fileName) { return a }
        let f = n.mediaFile(a.fileName, ext: AppModel.mediaExt(a))
        let attrs = try? FileManager.default.attributesOfItem(atPath: f.path)
        let size: Int64 = (attrs?[.size] as? NSNumber)?.int64Value ?? 0
        if size <= 0 { return a }
        var x = a
        x.fileName = n.mediaRef(f)
        return x
    }

    private func downloadedCopy(_ p: Post) -> Post {
        let n = net
        if !p.media.contains(where: { n.isRemote($0.fileName) }) { return p }
        var x = p
        x.media = p.media.map { downloadedCopy($0) }
        return x
    }

    /// Записи групп и страниц людей: скачанные файлы — вместо адресов на сервере.
    private func swapDownloaded() {
        let n = net
        var s = state
        s.groups = s.groups.map { g -> MemoryGroup in
            let remote = g.posts.contains { p in p.media.contains { n.isRemote($0.fileName) } }
            if !remote { return g }
            var x = g
            x.posts = g.posts.map { downloadedCopy($0) }
            return x
        }
        s.personPosts = s.personPosts.mapValues { list in list.map { downloadedCopy($0) } }
        state = s
    }

    private func localCopy(_ a: Attachment) -> Attachment {
        let n = net
        if !n.isRemote(a.fileName) { return a }
        let f = n.mediaFile(a.fileName, ext: AppModel.mediaExt(a))
        let attrs = try? FileManager.default.attributesOfItem(atPath: f.path)
        let size: Int64 = (attrs?[.size] as? NSNumber)?.int64Value ?? 0
        if size > 0 {
            var x = a
            x.fileName = n.mediaRef(f)
            return x
        }
        fetchFeedMedia(a)
        return a
    }

    private func fetchFeedMedia(_ a: Attachment) {
        if !fetchingMedia.insert(a.fileName).inserted { return }
        let n = net
        let path = a.fileName
        let ext = AppModel.mediaExt(a)
        Task { @MainActor [weak self] in
            let ok = (try? await n.fetchMedia(path, ext: ext)) != nil
            guard let self else { return }
            if ok && n === self.net {
                self.publishFeed()
                self.publishExplore()
                self.swapDownloaded()
            }
            // Не вышло (нет сети) — попробуем при следующем показе ленты
            if !ok { self.fetchingMedia.remove(path) }
        }
    }

    private func refreshNetCounters() {
        let jobs = net.uploads.all()
        let count = net.outbox.count
        let bytes = net.cache.sizeBytes()
        if state.uploads != jobs { state.uploads = jobs }
        if state.outboxCount != count { state.outboxCount = count }
        if state.cacheBytes != bytes { state.cacheBytes = bytes }
    }

    /// Есть ли сеть — от NetMonitor. Появилась — сразу отправить накопленное.
    func setDeviceOnline(_ online: Bool) {
        deviceOnline = online
        applyOnline()
    }

    func setDemoOffline(_ on: Bool) {
        state.demoOffline = on
        applyOnline()
    }

    func setMediaQuality(_ q: MediaQuality) {
        state.mediaQuality = q
    }

    private func applyOnline() {
        let online = deviceOnline && !state.demoOffline
        net.demo?.online = online
        let status: NetStatus
        if !online {
            status = .offline
        } else if state.netStatus == .serverDown {
            status = .serverDown
        } else {
            status = .online
        }
        if state.netStatus != status { state.netStatus = status }
        if online {
            net.wake()
            kickNet()
        }
    }

    /// Разбудить отправку: что-то добавили в очередь или появилась сеть.
    func kickNet() {
        netKick.kick()
    }

    /// Фоновая отправка: пока приложение открыто, догружает и отправляет.
    /// Ждёт пинка (kickNet) или ближайшей повторной попытки.
    func startNetLoop() {
        guard netTask == nil, demoReplies else { return }
        // Демо-сервер «присылает» события живого канала — выдаём их раз в секунду
        tickTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard let self else { return }
                self.tickRealtime()
            }
        }
        let kick = netKick
        netTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard let wait = await self?.netStep() else { return }
                if Task.isCancelled { return }
                await kick.wait(timeoutMs: wait)
            }
        }
    }

    /// Проход отправки, если есть что слать; ответ — сколько ждать до следующего (мс).
    @MainActor private func netStep() async -> Int64 {
        if state.netStatus != .offline && net.busy {
            await pumpNet()
        }
        if !net.busy { return 60_000 }
        let delta: Int64 = net.nextAttemptAt() - nowMs()
        return min(max(delta, 1_000), 30_000)
    }

    /// Один проход отправки: загрузки, потом очередь. Результат — на экраны.
    @MainActor func pumpNet() async {
        let n = net
        let r = await n.pump(onProgress: { [weak self] _ in
            let jobs = n.uploads.all()
            // В @Sendable-замыкание — не слабую переменную self, а постоянную ссылку
            guard let model = self else { return }
            DispatchQueue.main.async { model.state.uploads = jobs }
        })
        for item in r.sent {
            let op = item.op
            switch op.kind {
            case .createPost: clearOutboxKey(op.key)
            case .createGroupPost: clearGroupPostKey(op.key)
            case .sendMessage: markSent(op, answer: item.answer)
            // Номер сервера у записи, истории, PRISM и комментария — в adoptServerIds ниже
            case .createStory, .createPrism, .createComment, .saveCommunity, .like, .unlike, .call: break
            }
        }
        for job in r.uploads where job.state == .done {
            uploadCleanup(job)
        }
        for op in r.failed {
            switch op.kind {
            case .createPost:
                clearOutboxKey(op.key)
                state.netNotice = t("Запись не отправлена: файл не нашёлся. Она осталась только на этом телефоне.")
            case .sendMessage:
                markDelivered(op)
                state.netNotice = t("Сообщение не отправлено: вложение не нашлось.")
            case .createGroupPost:
                clearGroupPostKey(op.key)
                state.netNotice = t("Запись не отправлена: файл не нашёлся. Она осталась только на этом телефоне.")
            case .createPrism:
                state.netNotice = t("PRISM не отправлен: видео не нашлось. Он остался только на этом телефоне.")
            case .createComment:
                queuedComments.removeValue(forKey: op.target)
                state.netNotice = t("Комментарий не отправлен: фото или видео не нашлось.")
            case .createStory, .saveCommunity, .like, .unlike, .call: break
            }
        }
        let status: NetStatus
        if !deviceOnline || state.demoOffline {
            status = .offline
        } else if r.offline {
            status = .serverDown
        } else {
            status = .online
        }
        if state.netStatus != status { state.netStatus = status }
        if r.authLost && !state.signedOut { state.signedOut = true }
        refreshNetCounters()
        adoptServerIds()
    }

    /// Сообщение дошло до сервера: ✓ и время сервера (по нему — «прочитано до»).
    private func markSent(_ op: OutboxOp, answer: JSONObject?) {
        guard let o = Json.parse(op.payload), o["id"] != nil else { return }
        let localId = Json.long(o, "id")
        let sentAt: Int64 = answer.map { Json.long($0, "sentAt") } ?? 0
        updateMessage(Int(op.target), localId) { m in
            m.pending = false
            m.delivered = true
            m.sentAt = sentAt
        }
    }

    /// Запись ушла (или не уйдёт никогда) — больше не «ждёт сети».
    /// С сервером своя запись и история получают его номер: по нему
    /// комментарии, «нравится», просмотры, и лента не задваивает. Номер мог
    /// прийти и при фоновой отправке — тогда он ждёт в кэше сети.
    private func adoptServerIds() {
        let sent: [SentId] = net.takeServerIds()
        if sent.isEmpty || !serverMode { return }
        var posts: [Int64: Int64] = [:]
        var stories: [Int64: Int64] = [:]
        var groupPosts: [Int64: Int64] = [:]
        var prisms: [Int64: Int64] = [:]
        var personalSent: [Int64: Int64] = [:]
        for item in sent {
            switch item.kind {
            case .createPost: posts[item.localId] = item.serverId
            case .createStory: stories[item.localId] = item.serverId
            case .createGroupPost: groupPosts[item.localId] = item.serverId
            case .createPrism: prisms[item.localId] = item.serverId
            case .sendMessage: personalSent[item.localId] = item.serverId
            case .createComment:
                // Комментарий с файлами, ушедший через очередь, — с номером сервера
                queuedComments.removeValue(forKey: item.localId)
                if let postId = postOfComment(item.localId) {
                    let (local, server) = (item.localId, item.serverId)
                    updatePosts(postId) { p in
                        var seen = Set<Int64>()
                        p.commentList = p.commentList.map { $0.id == local ? Self.renumbered($0, server) : $0 }.filter { seen.insert($0.id).inserted }
                    }
                }
            default: break
            }
        }
        // «Личное»: время сервера — по нему удаление со всех своих телефонов
        if !personalSent.isEmpty {
            updateChat(personalChatId) { c in
                c.messages = c.messages.map { m -> Message in
                    guard let at = personalSent[m.id] else { return m }
                    var x = m
                    x.sentAt = at
                    x.pending = false
                    x.delivered = true
                    return x
                }
            }
        }
        serverStoryIds.formUnion(stories.values)
        let me = state.me.id
        var s = state
        s.posts = s.posts.map { p -> Post in
            guard p.author.id == me else { return p }
            var x = p
            if let id = posts[p.id] {
                x = Self.renumbered(p, id)
                x.outboxKey = ""
            }
            // Серия, начатая этой записью, — тоже с номером сервера
            if let sr = x.series, let id = posts[sr.id] { x.series?.id = id }
            return x
        }
        s.stories = s.stories.map { st -> Story in
            guard st.authorId == me, let id = stories[st.id] else { return st }
            return Self.renumbered(st, id)
        }
        // В «Актуальном» — тоже номер сервера
        if !stories.isEmpty {
            s.highlights = s.highlights.map { h -> Highlight in
                guard h.ownerId == me else { return h }
                var x = h
                x.storyIds = h.storyIds.map { stories[$0] ?? $0 }
                x.coverId = stories[h.coverId] ?? h.coverId
                return x
            }
        }
        if !groupPosts.isEmpty {
            s.groups = s.groups.map { g -> MemoryGroup in
                var x = g
                let renumbered: [Post] = g.posts.map { p -> Post in
                    guard p.author.id == me, let id = groupPosts[p.id] else { return p }
                    var y = Self.renumbered(p, id)
                    y.outboxKey = ""
                    return y
                }
                x.posts = Self.distinct(renumbered)
                return x
            }
        }
        if !prisms.isEmpty {
            let renumbered: [Prism] = s.prisms.map { p -> Prism in
                guard p.author.id == me, let id = prisms[p.id] else { return p }
                var x = Self.renumbered(p, id)
                x.outboxKey = ""
                return x
            }
            var seenPrisms = Set<Int64>()
            s.prisms = renumbered.filter { seenPrisms.insert($0.id).inserted }
            if let start = s.prismStartId, let id = prisms[start] { s.prismStartId = id }
        }
        state = s
        let serverStories = Set(stories.values)
        let touched = state.highlights.contains { h in h.ownerId == me && h.storyIds.contains { serverStories.contains($0) } }
        if touched { pushHighlights() }
    }

    /// Без повторов по номеру (первая остаётся).
    private static func distinct(_ posts: [Post]) -> [Post] {
        var seen = Set<Int64>()
        return posts.filter { seen.insert($0.id).inserted }
    }

    /// Тот же PRISM с другим номером.
    private static func renumbered(_ p: Prism, _ id: Int64) -> Prism {
        var x = Prism(id: id, author: p.author, caption: p.caption, music: p.music, seed: p.seed,
                      likes: p.likes, comments: p.comments)
        x.liked = p.liked
        x.durationMs = p.durationMs
        x.saved = p.saved
        x.commentList = p.commentList
        x.video = p.video
        x.cover = p.cover
        x.createdAt = p.createdAt
        x.outboxKey = p.outboxKey
        return x
    }

    /// Та же запись с другим номером (номер — let).
    private static func renumbered(_ p: Post, _ id: Int64) -> Post {
        var x = Post(id: id, author: p.author, text: p.text, minutesAgo: p.minutesAgo)
        x.artSeed = p.artSeed
        x.likes = p.likes
        x.liked = p.liked
        x.comments = p.comments
        x.media = p.media
        x.commentList = p.commentList
        x.createdAt = p.createdAt
        x.checkIn = p.checkIn
        x.poll = p.poll
        x.editedAt = p.editedAt
        x.repostOf = p.repostOf
        x.reposts = p.reposts
        x.place = p.place
        x.outboxKey = p.outboxKey
        x.commentsOff = p.commentsOff
        x.publishAt = p.publishAt
        x.series = p.series
        return x
    }

    /// Та же история с другим номером.
    private static func renumbered(_ st: Story, _ id: Int64) -> Story {
        var x = Story(id: id, authorId: st.authorId, createdAt: st.createdAt)
        x.media = st.media
        x.text = st.text
        x.bg = st.bg
        x.seed = st.seed
        x.closeFriends = st.closeFriends
        x.views = st.views
        return x
    }

    /// Запись в сообществе ушла (или уже не уйдёт) — больше не «отправляется».
    private func clearGroupPostKey(_ key: String) {
        let has = state.groups.contains { g in g.posts.contains { $0.outboxKey == key } }
        if !has { return }
        state.groups = state.groups.map { g -> MemoryGroup in
            var x = g
            x.posts = g.posts.map { p -> Post in
                guard p.outboxKey == key else { return p }
                var y = p
                y.outboxKey = ""
                return y
            }
            return x
        }
    }

    private func clearOutboxKey(_ key: String) {
        guard state.posts.contains(where: { $0.outboxKey == key }) else { return }
        state.posts = state.posts.map { p -> Post in
            guard p.outboxKey == key else { return p }
            var x = p
            x.outboxKey = ""
            return x
        }
    }

    /// Сообщение больше не ждёт очереди: ушло или не уйдёт никогда.
    private func markDelivered(_ op: OutboxOp) {
        guard let o = Json.parse(op.payload), o["id"] != nil else { return }
        let localId = Json.long(o, "id")
        updateMessage(Int(op.target), localId) { $0.pending = false }
    }

    private func updateMessage(_ chatId: Int, _ messageId: Int64, _ change: (inout Message) -> Void) {
        updateChat(chatId) { c in
            c.messages = c.messages.map { m -> Message in
                guard m.id == messageId else { return m }
                var x = m
                change(&x)
                return x
            }
        }
    }

    /// Долистали ленту до конца — подгрузить старое (в тестах — loadMoreFeedNow).
    func loadMoreFeed() {
        if !demoReplies || state.feedPaging.loading || state.feedPaging.end { return }
        Task { @MainActor [weak self] in
            await self?.loadMoreFeedNow()
        }
    }

    @MainActor func loadMoreFeedNow() async {
        guard let pager = feedPager else { return }
        state.feedPaging.loading = true
        state.feedPaging.error = nil
        let err = await pager.loadMore()
        publishFeed()
        if err?.kind == .offline && deviceOnline && !state.demoOffline { state.netStatus = .serverDown }
        if err == nil && state.netStatus == .serverDown { state.netStatus = .online }
        refreshNetCounters()
    }

    // MARK: - «Мгновения»

    /// Поставить своё мгновение на сутки (заменяет прежнее). Ответ — ошибка или nil.
    @discardableResult
    func setMoment(_ text: String, emoji: String = "") -> String? {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let e = String(emoji.trimmingCharacters(in: .whitespaces).prefix(Moments.maxEmoji))
        if clean.isEmpty && e.isEmpty { return t("Напишите пару слов") }
        if clean.count > Moments.maxText { return tf("Не длиннее %s знаков", Moments.maxText) }
        state.myMoment = Moment(userId: state.me.id, text: clean, emoji: e, createdAt: clock())
        state.notice = t("Мгновение видно друзьям сутки")
        if serverMode {
            _ = net.queueCall("PUT", "/v1/me/moment", body: ["text": clean, "emoji": e], coalesce: "moment")
            kickNet()
        }
        return nil
    }

    func clearMoment() {
        state.myMoment = nil
        if serverMode {
            _ = net.queueCall("DELETE", "/v1/me/moment", coalesce: "moment")
            kickNet()
        }
    }

    /// Ответить на мгновение друга — в личную переписку, с цитатой.
    @discardableResult
    func replyToMoment(_ m: Moment, _ text: String) -> String? {
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return t("Напишите ответ") }
        guard let chatId = chatWith(m.userId) else { return t("Не получилось открыть переписку") }
        send(chatId, Moments.reply(m, text))
        state.notice = t("Ответ ушёл в переписку")
        return nil
    }

    /// Мгновения с сервера: мои и друзей.
    @MainActor func syncMoments() async throws {
        let all = try await net.api.moments()
        let me = state.me.id
        state.moments = all.filter { $0.userId != me }
        if let mine = all.first(where: { $0.userId == me }), (state.myMoment?.createdAt ?? .distantPast) <= mine.createdAt {
            state.myMoment = mine
        }
    }

    // MARK: - Выбор ленты

    /// Открыть ленту: «Друзья», «Для вас» или свою. Своей такой нет — «Друзья».
    func chooseFeed(_ choice: FeedChoice) {
        if case .custom(let id) = choice, !state.customFeeds.contains(where: { $0.id == id }) {
            state.feedChoice = FeedChoice.friends.key
        } else {
            state.feedChoice = choice.key
        }
    }

    /// Редактор своей ленты: 0 — новая.
    func openFeedEditor(_ id: Int64 = 0) { state.feedEditorId = id }

    func closeFeedEditor() { state.feedEditorId = nil }

    /// Сохранить свою ленту (id 0 — новая) и открыть её. Ответ — ошибка или nil.
    @discardableResult
    func saveCustomFeed(_ feed: CustomFeed) -> String? {
        let name = String(feed.name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(FeedRank.maxName))
        if name.isEmpty { return t("Назовите ленту") }
        if feed.people.isEmpty && feed.kinds.isEmpty && feed.tags.isEmpty {
            return t("Выберите хотя бы одно правило: людей, тип записей или тег")
        }
        if feed.id == 0 && state.customFeeds.count >= FeedRank.maxFeeds { return tf("Своих лент — не больше %s", FeedRank.maxFeeds) }
        var saved = feed
        saved.name = name
        if saved.id == 0 { saved.id = newId() }
        if let i = state.customFeeds.firstIndex(where: { $0.id == saved.id }) {
            state.customFeeds[i] = saved
        } else {
            state.customFeeds.append(saved)
        }
        state.feedChoice = FeedChoice.custom(saved.id).key
        state.feedEditorId = nil
        return nil
    }

    func deleteCustomFeed(_ id: Int64) {
        state.customFeeds.removeAll { $0.id == id }
        if state.feedChoice == FeedChoice.custom(id).key { state.feedChoice = FeedChoice.friends.key }
        state.feedEditorId = nil
    }

    /// «Почему я это вижу» у записи.
    func showWhy(_ postId: Int64) { state.whyPostId = postId }

    func closeWhy() { state.whyPostId = nil }

    /// «Лента с концом»: дочитали до отметки — запомнить (отметка этого запуска остаётся).
    func markFeedSeen() {
        let at = FeedEnd.seenAt(state.feedWithOlder, before: state.feedSeenAt)
        if at != state.feedSeenAt { state.feedSeenAt = at }
    }

    /// Показать то, что уже видели (под отметкой «Новое закончилось»).
    func showSeenFeed() { state.feedShowSeen = true }

    /// Обновили ленту вручную: всё виденное — под отметку.
    func restartFeedEnd() {
        state.feedMark = state.feedSeenAt
        state.feedShowSeen = false
    }

    /// Потянули ленту вниз: заново с сервера.
    func refreshFeed() {
        restartFeedEnd()
        if !demoReplies { return }
        Task { @MainActor [weak self] in
            await self?.refreshFeedNow()
        }
    }

    @MainActor func refreshFeedNow() async {
        guard let pager = feedPager else { return }
        await pager.refresh()
        publishFeed()
        refreshNetCounters()
        try? await syncWitness()
        if serverMode {
            try? await syncScheduled()
            try? await syncCapsules()
            try? await syncMoments()
            try? await syncStories()
            await refreshExplore()
        }
    }

    @ObservationIgnored private var explorePager: Pager<Post>?

    private func publishExplore() {
        guard let p = explorePager?.state else { return }
        let paging = FeedPaging(loading: p.loading, end: p.end, fromCache: p.fromCache, cachedAt: p.cachedAt, error: p.error?.kind)
        let items: [Post] = withLocalMedia(p.items)
        state.explore = items
        state.explorePaging = paging
    }

    /// «Интересное» заново (с сервером; у демо его нет).
    @MainActor func refreshExplore() async {
        if !serverMode { return }
        guard let pager = explorePager else { return }
        _ = await pager.refresh()
        publishExplore()
    }

    /// Долистали «Интересное» до конца — следующая страница.
    func loadMoreExplore() {
        let paging = state.explorePaging
        if !serverMode || paging.loading || paging.end { return }
        guard let pager = explorePager else { return }
        Task { @MainActor [weak self] in
            _ = await pager.loadMore()
            self?.publishExplore()
        }
    }

    func pauseUpload(_ id: String) {
        net.uploads.pause(id)
        refreshNetCounters()
    }

    func resumeUpload(_ id: String) {
        net.uploads.resume(id)
        refreshNetCounters()
        kickNet()
    }

    /// Отменить загрузку: её запись или сообщение не уйдёт (останется
    /// только на этом телефоне), остальные загрузки того же — тоже снимаются.
    func cancelUpload(_ id: String) {
        guard let job = net.uploads.get(id) else { return }
        for j in net.uploads.all() where j.owner == job.owner {
            uploadCleanup(j)
            net.uploads.remove(j.id)
        }
        if let op = net.outbox.get(job.owner) {
            net.outbox.remove(op.key)
            if op.kind == .createPost { clearOutboxKey(op.key) }
            if op.kind == .createGroupPost { clearGroupPostKey(op.key) }
            if op.kind == .sendMessage { markDelivered(op) }
        }
        refreshNetCounters()
    }

    /// Стереть сохранённые страницы (очередь и загрузки — не трогаем).
    func clearNetCache() {
        net.cache.clearPages()
        feedPager = net.feedPager()
        explorePager = net.explorePager()
        publishFeed()
        publishExplore()
        refreshNetCounters()
    }

    func dismissNetNotice() {
        state.netNotice = nil
    }

    // MARK: - PRISM

    func togglePrismCommentLike(_ prismId: Int64, _ commentId: Int64) {
        updatePrism(prismId) { p in
            p.commentList = p.commentList.map { Self.flipLike($0, commentId) }
        }
        if !isServerPost(prismId) || !isServerComment(commentId) { return }
        let comment = findPrismIn(prismId)?.commentList.first { $0.id == commentId }
        guard let liked = comment?.liked else { return }
        net.queueCall(liked ? "PUT" : "DELETE", "/v1/comments/\(commentId)/like", coalesce: "clike:\(commentId)")
        kickNet()
    }

    private func findPrismIn(_ id: Int64) -> Prism? { state.prisms.first { $0.id == id } }

    func togglePrismLike(_ prismId: Int64) {
        updatePrism(prismId) { p in
            p.likes += p.liked ? -1 : 1
            p.liked.toggle()
        }
        if isServerPost(prismId), let p = findPrismIn(prismId) { net.queueLike(prismId, liked: p.liked) }
        kickNet()
    }

    /// Когда PRISM с сервера сверялись в последний раз (мс).
    @ObservationIgnored private var prismsSyncedAt: Int64 = 0

    /// PRISM с сервера: новые ролики — когда скачано видео (и обложка);
    /// удалённые на сервере — уходят. Свои ещё не отправленные — остаются.
    @MainActor func syncPrisms() async throws {
        let now = nowMs()
        if !serverMode || now - prismsSyncedAt < 30_000 { return }
        prismsSyncedAt = now
        let n = net
        let page = try await n.api.prisms(nil, limit: 30)
        let blocked = state.blocked
        let fresh: [Prism] = page.items.filter { !blocked.contains($0.author.id) }
        var ids: [Int64: Prism] = [:]
        for p in fresh { ids[p.id] = p }
        let me = state.me.id
        // Удалённым считаем только то, что должно было попасть в эту страницу (не старее её конца);
        // сохранённые в закладки и свои — остаются
        let times: [Int64] = page.items.map { Json.ms($0.createdAt) }
        let oldest: Int64 = page.next == nil ? Int64.min : (times.min() ?? Int64.min)
        let kept: [Prism] = state.prisms.filter { p in
            if !isServerPost(p.id) || ids[p.id] != nil { return true }
            return p.author.id == me || p.saved || Json.ms(p.createdAt) < oldest
        }
        state.prisms = kept.map { p -> Prism in
            guard let f = ids[p.id] else { return p }
            var x = p
            x.likes = f.likes
            x.liked = f.liked
            x.comments = f.comments
            x.caption = f.caption
            return x
        }
        peopleChanged()
        for p in fresh {
            if state.prisms.contains(where: { $0.id == p.id }) { continue }
            guard let local = await downloadedPrism(p, n) else { continue }
            if state.prisms.contains(where: { $0.id == p.id }) { continue }
            let all: [Prism] = state.prisms + [local]
            state.prisms = all.sorted { Json.ms($0.createdAt) > Json.ms($1.createdAt) }
        }
    }

    /// PRISM с сервера со скачанными видео и обложкой; видео не скачалось — nil.
    @MainActor private func downloadedPrism(_ p: Prism, _ n: Net) async -> Prism? {
        guard let video = p.video else { return nil }
        guard let vf = try? await n.fetchMedia(video.fileName, ext: AppModel.mediaExt(video)) else { return nil }
        var local = p
        local.video?.fileName = n.mediaRef(vf)
        local.cover = nil
        if let c = p.cover, let cf = try? await n.fetchMedia(c.fileName, ext: AppModel.mediaExt(c)) {
            var x = c
            x.fileName = n.mediaRef(cf)
            local.cover = x
        }
        return local
    }

    /// Комментарии к PRISM с сервера — при открытии обсуждения.
    private func loadPrismComments(_ prismId: Int64) {
        if !isServerPost(prismId) { return }
        let n = net
        Task { @MainActor [weak self] in
            guard let list = try? await n.api.comments(prismId), let self else { return }
            let meId = self.state.me.id
            self.updatePrism(prismId) { p in
                let pending: [Comment] = p.commentList.filter { !self.isServerComment($0.id) && $0.author.id == meId }
                p.commentList = list + pending
                p.comments = list.count + pending.count
            }
            self.peopleChanged()
        }
    }

    /// «Сохранить»: закладка, ролик появляется в «Сохранённом» в профиле.
    func togglePrismSave(_ prismId: Int64) {
        updatePrism(prismId) { $0.saved.toggle() }
    }

    func addPrismComment(_ prismId: Int64, _ text: String, replyTo: String? = nil, sticker: Attachment? = nil) {
        let trimmed = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1000))
        if trimmed.isEmpty && sticker == nil { return }
        let comment = Comment(id: newId(), author: state.me, text: trimmed, createdAt: clock(), replyTo: replyTo, sticker: sticker)
        updatePrism(prismId) { p in
            p.comments += 1
            p.commentList.append(comment)
        }
        if !isServerPost(prismId) { return }
        let n = net
        Task { @MainActor [weak self] in
            let saved: Comment
            do {
                saved = try await n.api.addComment(prismId, comment, key: n.newKey())
            } catch {
                self?.updatePrism(prismId) { p in
                    p.comments = max(0, p.comments - 1)
                    p.commentList.removeAll { $0.id == comment.id }
                }
                self?.state.notice = t("Комментарий не отправлен — проверьте сеть")
                return
            }
            self?.updatePrism(prismId) { p in
                p.commentList = p.commentList.map { $0.id == comment.id ? saved : $0 }
            }
        }
    }

    func deletePrismComment(_ prismId: Int64, _ commentId: Int64) {
        let meId = state.me.id
        guard let prism = findPrismIn(prismId) else { return }
        // Свой — всегда; под своим роликом — любой
        let mineToo = prism.author.id == meId
        let allowed = prism.commentList.contains { $0.id == commentId && ($0.author.id == meId || mineToo) }
        if !allowed { return }
        updatePrism(prismId) { p in
            p.commentList.removeAll { $0.id == commentId }
            p.comments = max(0, p.comments - 1)
        }
        if isServerPost(prismId) && isServerComment(commentId) { net.queueCall("DELETE", "/v1/comments/\(commentId)") }
        kickNet()
    }

    /// Открыть вкладку PRISM на нужном ролике — из «Сохранённого».
    func openPrism(_ prismId: Int64) {
        selectTab(.prism)
        state.prismStartId = prismId
    }

    /// Свой PRISM: камера → редактор → публикация.
    func openPrismCreator() { state.creatingPrism = true }

    func closePrismCreator() { state.creatingPrism = false }

    /// Опубликовать свой ролик: готовое видео из редактора, обложка,
    /// подпись и что звучит. Ролик встаёт первым во вкладке PRISM.
    func publishPrism(video: Attachment, cover: Attachment?, caption: String, music: String, durationMs: Double) {
        Telemetry.track(.prismPublished)
        let id = newId()
        let text = String(caption.trimmingCharacters(in: .whitespacesAndNewlines).prefix(300))
        let sound = music.trimmingCharacters(in: .whitespaces)
        let prism = Prism(
            id: id, author: state.me, caption: text,
            music: sound.isEmpty ? tf("Оригинальный звук · %s", state.me.name) : sound,
            seed: Int(id % 97), likes: 0, comments: 0,
            durationMs: max(1000, durationMs), video: video, cover: cover, createdAt: clock()
        )
        state.prisms.insert(prism, at: 0)
        state.creatingPrism = false
        selectTab(.prism)
        state.prismStartId = id
        // С сервером — в очередь: видео загрузится, ролик уйдёт и получит номер сервера
        if serverMode {
            let key = net.queuePrism(prism)
            updatePrism(id) { $0.outboxKey = key }
            refreshNetCounters()
            kickNet()
        }
    }

    /// Удалить свой ролик. Файлы удаляет экран — модель о файлах не знает.
    func deletePrism(_ prismId: Int64) {
        let meId = state.me.id
        if let own = findPrismIn(prismId), own.author.id == meId { dropOnServer(prismId, own.outboxKey) }
        state.prisms.removeAll { $0.id == prismId && $0.author.id == meId }
    }

    /// Удалить на сервере: ещё не ушедшее — снять из очереди (а если как раз
    /// уходит — удалить, когда придёт номер); ушедшее — DELETE.
    private func dropOnServer(_ postId: Int64, _ outboxKey: String) {
        if !outboxKey.isEmpty {
            net.discard(outboxKey)
        } else if isServerPost(postId) {
            net.queueCall("DELETE", "/v1/posts/\(postId)")
        }
        refreshNetCounters()
        kickNet()
    }

    func consumePrismStart() {
        state.prismStartId = nil
    }

    private func updatePrism(_ prismId: Int64, _ change: (inout Prism) -> Void) {
        state.prisms = state.prisms.map { prism in
            var p = prism
            if p.id == prismId { change(&p) }
            return p
        }
    }

    // MARK: - Студия и витрина

    /// Новый стикер — первым в «Студии».
    func addSticker(_ sticker: Sticker) {
        state.stickers = [sticker] + state.stickers.filter { $0.id != sticker.id }
    }

    /// Убрать стикер из «Студии». Файл удаляет экран.
    func deleteSticker(_ stickerId: String) {
        state.stickers.removeAll { $0.id == stickerId }
    }

    /// Закрепить свою запись в витрине профиля или открепить. Бесплатно —
    /// три записи (четвёртая открывает шторку Memory+), в Memory+ — шесть
    /// (седьмая вытесняет самую давнюю).
    func toggleProfilePin(_ postId: Int64) {
        let meId = state.me.id
        let adding = !state.profilePins.contains(postId) && state.posts.contains(where: { $0.id == postId && $0.author.id == meId })
        if adding && state.profilePins.count >= Premium.freePins && !require(.pins) { return }
        let limit = has(.pins) ? Premium.plusPins : Self.maxPins
        if state.profilePins.contains(postId) {
            state.profilePins.removeAll { $0 == postId }
        } else if state.posts.contains(where: { $0.id == postId && $0.author.id == meId }) {
            state.profilePins = Array(([postId] + state.profilePins).prefix(limit))
        }
    }

    /// Удалить свою запись из ленты. Файлы удаляет экран.
    func deletePost(_ postId: Int64) {
        let meId = state.me.id
        if let own = state.posts.first(where: { $0.id == postId && $0.author.id == meId }) {
            dropOnServer(postId, own.outboxKey)
        }
        state.posts.removeAll { $0.id == postId && $0.author.id == meId }
        state.profilePins.removeAll { $0 == postId }
    }

    // MARK: - Моя музыка

    /// Новые треки — в начало списка; уже загруженные (тот же файл) не повторяются.
    func addTracks(_ tracks: [MusicTrack]) {
        let known = Set(state.tracks.map(\.fileName))
        state.tracks = tracks.filter { !known.contains($0.fileName) } + state.tracks
    }

    /// Удалить трек: он уходит и из всех плейлистов.
    func deleteTrack(_ trackId: String) {
        state.tracks.removeAll { $0.id == trackId }
        state.playlists = state.playlists.map { p in
            var p = p
            p.trackIds.removeAll { $0 == trackId }
            return p
        }
    }

    /// Новый плейлист; ответ — его номер, nil — пустое название.
    @discardableResult
    func createPlaylist(_ name: String) -> Int64? {
        let title = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(60))
        if title.isEmpty { return nil }
        // Бесплатно — три плейлиста
        if state.playlists.count >= Premium.freePlaylists && !require(.playlists) { return nil }
        let id = newId()
        state.playlists.append(Playlist(id: id, name: title))
        return id
    }

    func renamePlaylist(_ playlistId: Int64, _ name: String) {
        let title = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(60))
        if title.isEmpty { return }
        updatePlaylist(playlistId) { $0.name = title }
    }

    func deletePlaylist(_ playlistId: Int64) {
        state.playlists.removeAll { $0.id == playlistId }
    }

    /// Добавить трек в плейлист; уже добавленный не повторяется.
    func addToPlaylist(_ playlistId: Int64, _ trackId: String) {
        guard state.track(trackId) != nil else { return }
        updatePlaylist(playlistId) { p in
            if !p.trackIds.contains(trackId) { p.trackIds.append(trackId) }
        }
    }

    func removeFromPlaylist(_ playlistId: Int64, _ trackId: String) {
        updatePlaylist(playlistId) { $0.trackIds.removeAll { $0 == trackId } }
    }

    /// Сдвинуть трек в плейлисте на шаг вверх (-1) или вниз (+1).
    func moveInPlaylist(_ playlistId: Int64, _ trackId: String, step: Int) {
        updatePlaylist(playlistId) { p in
            guard let i = p.trackIds.firstIndex(of: trackId) else { return }
            let j = i + step
            guard p.trackIds.indices.contains(j) else { return }
            p.trackIds.swapAt(i, j)
        }
    }

    private func updatePlaylist(_ playlistId: Int64, _ change: (inout Playlist) -> Void) {
        state.playlists = state.playlists.map { p in
            var p = p
            if p.id == playlistId { change(&p) }
            return p
        }
    }

    // MARK: - Группы

    /// Группа поверх вкладки; из раздела профиля «назад» вернёт в него.
    func openGroup(_ groupId: Int) {
        if isServerGroup(groupId) && demoReplies {
            Task { @MainActor [weak self] in await self?.loadCommunity(groupId) }
        }
        if !(state.tab == .profile && state.profileSection != nil) {
            state.tab = .groups
        }
        state.openGroupId = groupId
        state.groupSettingsOpen = false
        state.openPersonId = nil
    }

    // MARK: - Расшифровка голосовых и видео

    @ObservationIgnored private var speech: SpeechEngine?

    /// Распознавание речи на телефоне — из MemoryApp (в тестах — подмена).
    func attachSpeech(_ engine: SpeechEngine) { speech = engine }

    /// Есть ли на этом телефоне расшифровка вообще.
    var canTranscribe: Bool { speech?.available ?? false }

    /// Что показать под вложением: готовый текст, ход расшифровки или ошибку.
    func transcriptOf(_ a: Attachment) -> TranscriptState? {
        let key = Transcripts.key(a)
        if let text = state.transcripts[key] { return .done(text) }
        return state.transcribing[key]
    }

    /// Расшифровать голосовое или видео на телефоне; готовое — запоминается.
    func transcribe(_ a: Attachment) {
        let key = Transcripts.key(a)
        guard Transcripts.eligible(a), state.transcripts[key] == nil else { return }
        if case .working = state.transcribing[key] { return }
        guard let engine = speech, engine.available else {
            state.transcribing[key] = .failed(t("На этом телефоне расшифровка недоступна"))
            return
        }
        if Transcripts.tooLong(a) {
            state.transcribing[key] = .failed(t("Длиннее 10 минут — такое не расшифровываем"))
            return
        }
        if net.isRemote(a.fileName) {
            state.transcribing[key] = .failed(t("Файл ещё не скачан — откройте его и попробуйте снова"))
            return
        }
        state.transcribing[key] = .working(0)
        let url = MediaFiles.url(a)
        // «ru» без страны распознавание не всегда понимает — с регионом
        let id = L10n.shared.locale.identifier.replacingOccurrences(of: "_", with: "-")
        let language = id.contains("-") ? id : id + "-RU"
        Task { @MainActor [weak self] in
            do {
                let text = try await engine.transcribe(url, language: language) { p in
                    Task { @MainActor [weak self] in
                        guard let self, case .working = self.state.transcribing[key] else { return }
                        self.state.transcribing[key] = .working(p)
                    }
                }
                guard let self else { return }
                self.state.transcripts[key] = text
                self.state.transcribing[key] = nil
            } catch {
                guard let self else { return }
                self.state.transcribing[key] = .failed((error as? TranscriptError)?.reason ?? t("Не получилось расшифровать"))
            }
        }
    }

    /// Ещё раз после ошибки.
    func retryTranscript(_ a: Attachment) {
        state.transcribing[Transcripts.key(a)] = nil
        transcribe(a)
    }

    // MARK: - Заметки читателей

    /// Заметки бывают только у записей на сервере (не в демо).
    func canNote(_ post: Post) -> Bool { isServerPost(post.id) && post.publishAt == nil && post.artSeed == nil }

    func openNotes(_ postId: Int64) {
        state.notesSheet = NotesSheet(postId: postId)
        guard isServerPost(postId) else {
            state.notesSheet?.loading = false
            state.notesSheet?.error = t("Заметки читателей работают с сервером")
            return
        }
        Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let r = try await self.net.api.notes(postId)
                guard self.state.notesSheet?.postId == postId else { return }
                self.state.notesSheet = NotesSheet(postId: postId, items: ReaderNotes.sorted(r.items), canWrite: r.canWrite, loading: false)
            } catch {
                guard self.state.notesSheet?.postId == postId else { return }
                self.state.notesSheet?.loading = false
                self.state.notesSheet?.error = ReaderNotes.errorText(error)
            }
        }
    }

    func closeNotes() { state.notesSheet = nil }

    /// Написать заметку: текст 10…500 знаков, источник — ссылка (можно без). done(ошибка словами или nil).
    func writeNote(_ text: String, source: String, done: @escaping (String?) -> Void) {
        guard let sheet = state.notesSheet else { return }
        if let problem = ReaderNotes.problem(text, source: source) { done(problem); return }
        Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let n = try await self.net.api.addNote(sheet.postId, text: text.trimmingCharacters(in: .whitespacesAndNewlines),
                                                       source: source.trimmingCharacters(in: .whitespacesAndNewlines), key: UUID().uuidString)
                if self.state.notesSheet?.postId == sheet.postId {
                    // Сначала читаем, потом пишем: «x?.y = …x…» в одном выражении — двойной доступ к state и падение
                    let items = ReaderNotes.sorted((self.state.notesSheet?.items ?? []) + [n])
                    self.state.notesSheet?.items = items
                    self.state.notesSheet?.canWrite = false
                }
                done(nil)
            } catch {
                done(ReaderNotes.errorText(error))
            }
        }
    }

    /// Оценить заметку: true — полезно, false — нет; то же ещё раз — снять оценку.
    func rateNote(_ noteId: Int64, helpful: Bool) {
        guard let sheet = state.notesSheet, let before = sheet.items.first(where: { $0.id == noteId }), before.canRate else { return }
        let next: Bool? = before.rating == helpful ? nil : helpful
        let put: (NoteItem) -> Void = { [weak self] n in
            guard let self, self.state.notesSheet?.postId == sheet.postId else { return }
            let items = (self.state.notesSheet?.items ?? []).map { $0.id == noteId ? n : $0 }
            self.state.notesSheet?.items = items
        }
        put(ReaderNotes.rated(before, next))
        Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let n = try await self.net.api.rateNote(noteId, helpful: next)
                put(n)
                // Заметку начали (или перестали) показывать — обновить запись в ленте
                if n.shown != before.shown { self.refreshNoteOf(sheet.postId) }
            } catch {
                put(before)
                self.state.notice = ReaderNotes.errorText(error)
            }
        }
    }

    func deleteNote(_ noteId: Int64) {
        guard let sheet = state.notesSheet else { return }
        Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                try await self.net.api.deleteNote(noteId)
                if self.state.notesSheet?.postId == sheet.postId {
                    self.state.notesSheet?.items.removeAll { $0.id == noteId }
                    self.state.notesSheet?.canWrite = true
                }
                self.refreshNoteOf(sheet.postId)
            } catch {
                self.state.notice = ReaderNotes.errorText(error)
            }
        }
    }

    /// Заметка под записью — как сейчас на сервере.
    private func refreshNoteOf(_ postId: Int64) {
        Task { @MainActor [weak self] in
            guard let self, let fresh = try? await self.net.api.post(postId) else { return }
            self.updatePosts(postId) { $0.note = fresh.note }
        }
    }

    // MARK: - Статистика автора

    /// Чужие записи, которые показались на экране — уйдут на сервер пачкой.
    @ObservationIgnored private var seenPosts: [Int64] = []
    @ObservationIgnored private var viewsFlushAt: Date = .distantPast

    /// Запись показалась в ленте: просмотр (свои и ещё не отправленные не считаются).
    func sawPost(_ postId: Int64) {
        guard serverMode, isServerPost(postId), let p = state.findPost(postId), p.author.id != state.me.id else { return }
        if !seenPosts.contains(postId) { seenPosts.append(postId) }
        let now = clock()
        if seenPosts.count >= 50 || now.timeIntervalSince(viewsFlushAt) > 60 { flushViews(now) }
    }

    /// Отправить накопленные просмотры (раз в минуту или по 50).
    func flushViews(_ now: Date? = nil) {
        guard !seenPosts.isEmpty else { return }
        let ids = seenPosts
        seenPosts = []
        viewsFlushAt = now ?? clock()
        _ = net.queueCall("POST", "/v1/views", body: ["ids": ids])
        kickNet()
    }

    /// Загрузить статистику за days дней: с сервера — точную, без него — примерную.
    func loadStats(_ days: Int? = nil) {
        let days = days ?? state.statsDays
        state.statsDays = days
        guard serverMode, demoReplies else {
            state.statsLoading = false
            state.authorStats = AuthorStatsMath.estimate(state.posts, meId: state.me.id, followers: state.me.followers, days: days, now: clock())
            return
        }
        state.statsLoading = true
        if state.authorStats?.days != days { state.authorStats = nil }
        let offset = TimeZone.current.secondsFromGMT(for: clock()) / 3600
        Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let st = try await self.net.api.stats(days: days, offsetHours: offset)
                if self.state.statsDays == days {
                    self.state.authorStats = st
                    self.state.statsLoading = false
                }
            } catch {
                self.state.statsLoading = false
                self.state.notice = t("Не получилось загрузить статистику")
            }
        }
    }

    // MARK: - Живой чат группы

    @ObservationIgnored private var roomTask: Task<Void, Never>?
    @ObservationIgnored private var roomSeq: Int64 = -1

    /// Открыть живой чат группы; пока открыт — догоняем раз в 10 секунд (если события не дошли).
    func openRoom(_ groupId: Int) {
        guard let g = state.groups.first(where: { $0.id == groupId }) else { return }
        if !g.joined {
            state.notice = t("Сначала вступите в группу")
            return
        }
        state.liveRoom = LiveRoom(communityId: groupId, loading: isServerGroup(groupId))
        roomTask?.cancel()
        guard isServerGroup(groupId), demoReplies else { return }
        roomTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard let self, let room = self.state.liveRoom, room.communityId == groupId else { return }
                do {
                    let r = try await self.net.api.communityChat(groupId, after: LiveChat.lastId(room))
                    if var now = self.state.liveRoom, now.communityId == groupId {
                        now = LiveChat.merge(now, r.items.filter { !self.state.blocked.contains($0.authorId) }, meId: self.state.me.id)
                        now.online = r.online
                        now.loading = false
                        now.error = nil
                        self.state.liveRoom = now
                    }
                } catch {
                    if self.state.liveRoom?.communityId == groupId {
                        self.state.liveRoom?.loading = false
                        self.state.liveRoom?.error = t("Нет связи")
                    }
                }
                try? await Task.sleep(nanoseconds: 10_000_000_000)
            }
        }
    }

    func closeRoom() {
        roomTask?.cancel()
        roomTask = nil
        state.liveRoom = nil
    }

    /// Написать в живой чат: сразу на экране, на сервер — через очередь.
    @discardableResult
    func sayInRoom(_ text: String, replyTo: Int64 = 0) -> String? {
        guard let room = state.liveRoom else { return nil }
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if clean.isEmpty { return nil }
        if clean.count > LiveChat.maxText { return tf("Не длиннее %s знаков", LiveChat.maxText) }
        let server = isServerGroup(room.communityId)
        let m = RoomMessage(id: roomSeq, communityId: room.communityId, authorId: state.me.id, text: clean,
                            sentAt: Int64(clock().timeIntervalSince1970 * 1000), replyTo: replyTo, pending: server)
        roomSeq -= 1
        // Сначала читаем, потом пишем: «x?.y = …x…» в одном выражении — двойной доступ к state и падение
        let messages = Array(((state.liveRoom?.messages ?? []) + [m]).suffix(LiveChat.keep))
        state.liveRoom?.messages = messages
        if server {
            var body: JSONObject = ["text": clean]
            if replyTo > 0 { body["replyTo"] = replyTo }
            _ = net.queueCall("POST", "/v1/communities/\(room.communityId)/chat", body: body, coalesce: "room:\(m.id)")
            kickNet()
        } else if demoReplies {
            demoRoomReply(room.communityId)
        }
        return nil
    }

    /// Удалить своё (или любое — в своей группе).
    func deleteRoomMessage(_ id: Int64) {
        guard let room = state.liveRoom, let m = room.messages.first(where: { $0.id == id }) else { return }
        let mine = state.groups.first { $0.id == room.communityId }?.mine ?? false
        if m.authorId != state.me.id && !mine { return }
        state.liveRoom?.messages.removeAll { $0.id == id }
        if !m.pending && isServerGroup(room.communityId) {
            _ = net.queueCall("DELETE", "/v1/communities/\(room.communityId)/chat/\(id)", coalesce: "room-del:\(id)")
            kickNet()
        }
    }

    /// Событие живого канала: новое сообщение в открытом чате или удалённое.
    private func onRoomEvent(_ communityId: Int, _ message: JSONObject?, _ deleted: Int64) {
        guard let room = state.liveRoom, room.communityId == communityId else { return }
        if deleted > 0 {
            state.liveRoom?.messages.removeAll { $0.id == deleted }
        } else if let message {
            let m = LiveChat.of(message)
            if state.blocked.contains(m.authorId) { return }
            state.liveRoom = LiveChat.merge(room, [m], meId: state.me.id)
        }
    }

    /// Демо: кто-нибудь из участников отвечает через пару секунд.
    private func demoRoomReply(_ groupId: Int) {
        guard let who = state.friends.randomElement() else { return }
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(1_500_000_000 + Int.random(in: 0...2_000_000_000)))
            guard let self, self.state.liveRoom?.communityId == groupId else { return }
            let m = RoomMessage(id: self.roomSeq, communityId: groupId, authorId: who.id, text: LiveChat.demoReplies.randomElement() ?? "👍",
                                sentAt: Int64(self.clock().timeIntervalSince1970 * 1000))
            self.roomSeq -= 1
            self.state.liveRoom?.messages.append(m)
            let online = max(self.state.liveRoom?.online ?? 0, 2)
            self.state.liveRoom?.online = online
        }
    }

    func closeGroup() {
        closeRoom()
        state.openGroupId = nil
        state.groupSettingsOpen = false
    }

    func openGroupSettings() {
        state.groupSettingsOpen = state.openGroupId != nil
    }

    func closeGroupSettings() {
        state.groupSettingsOpen = false
    }

    /// Название, описание и тема своей группы. Ошибка — текст для экрана, nil — сохранено.
    @discardableResult
    func updateGroup(_ groupId: Int, name: String, description: String, topic: String) -> String? {
        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if title.count < 3 { return t("Название — от 3 символов") }
        if title.count > 40 { return t("Название — не длиннее 40 символов") }
        if state.groups.contains(where: { $0.id != groupId && $0.name.lowercased() == title.lowercased() }) {
            return tf("Группа «%s» уже есть", title)
        }
        updateOwnGroup(groupId) { g in
            g.name = title
            g.description = String(description.trimmingCharacters(in: .whitespacesAndNewlines).prefix(500))
            if !topic.isEmpty { g.topic = topic }
        }
        return nil
    }

    /// Новая заставка (фото) или nil — вернуть туманность. Старый файл удаляет экран.
    func setGroupCover(_ groupId: Int, _ cover: Attachment?) {
        updateOwnGroup(groupId) { $0.cover = cover }
    }

    func setGroupOnlyOwnerPosts(_ groupId: Int, _ only: Bool) {
        updateOwnGroup(groupId) { $0.onlyOwnerPosts = only }
    }

    /// Закрепить запись в своей группе; та же запись ещё раз — открепить.
    func togglePinGroupPost(_ groupId: Int, _ postId: Int64) {
        updateOwnGroup(groupId) { g in
            guard g.posts.contains(where: { $0.id == postId }) else { return }
            g.pinnedPostId = g.pinnedPostId == postId ? nil : postId
        }
    }

    /// Удалить запись в группе: свою — всегда, любую — в своей группе. Файлы удаляет экран.
    func deleteGroupPost(_ groupId: Int, _ postId: Int64) {
        let meId = state.me.id
        let g0 = state.groups.first { $0.id == groupId }
        if let g0, let p0 = g0.posts.first(where: { $0.id == postId }), p0.author.id == meId || g0.mine {
            dropOnServer(postId, p0.outboxKey)
        }
        state.groups = state.groups.map { group in
            var g = group
            if g.id == groupId, let post = g.posts.first(where: { $0.id == postId }), post.author.id == meId || g.mine {
                g.posts.removeAll { $0.id == postId }
                if g.pinnedPostId == postId { g.pinnedPostId = nil }
            }
            return g
        }
    }

    private func updateOwnGroup(_ groupId: Int, _ change: (inout MemoryGroup) -> Void) {
        let before = state.groups.first { $0.id == groupId }
        state.groups = state.groups.map { group in
            var g = group
            if g.id == groupId && g.mine { change(&g) }
            return g
        }
        // Своё сообщество на сервере — целиком, с фото (уже загруженные — ссылкой)
        guard let after = state.groups.first(where: { $0.id == groupId }) else { return }
        if isServerGroup(groupId) && after.mine && after != before {
            net.queueCommunity(after)
            refreshNetCounters()
            kickNet()
        }
    }

    // MARK: Сообщества на сервере

    /// Группа с сервера поверх той, что на телефоне: записи и «без звука» —
    /// здешние; фото — здешний файл, если он есть, иначе скачанная копия.
    private func mergeServerGroup(_ local: MemoryGroup?, _ srv: MemoryGroup) -> MemoryGroup {
        var known: [String: Attachment] = [:]
        if let c = local?.cover { known[c.id] = c }
        for pr in local?.shop ?? [] {
            for a in pr.photos { known[a.id] = a }
        }
        func pick(_ a: Attachment) -> Attachment {
            if let k = known[a.id], !k.fileName.isEmpty, !net.isRemote(k.fileName),
               FileManager.default.fileExists(atPath: MediaFiles.url(k).path) {
                return k
            }
            return downloadedCopy(a)
        }
        var g = srv
        g.posts = local?.posts ?? []
        g.muted = local?.muted ?? false
        g.cover = srv.cover.map { pick($0) }
        g.shop = srv.shop.map { pr -> Product in
            var x = pr
            x.photos = pr.photos.map { pick($0) }
            return x
        }
        // Своё фото фона на сервер не уходит — у себя оно остаётся
        let ownPhoto = local?.mine == true && !(local?.backdrop?.photo ?? "").isEmpty
        if ownPhoto && srv.backdrop == nil { g.backdrop = local?.backdrop }
        return g
    }

    /// Фото групп, которых ещё нет на телефоне, — скачать и показать.
    @MainActor private func fetchGroupMedia(_ groupIds: [Int]) async {
        let n = net
        for id in groupIds {
            guard let g = state.groups.first(where: { $0.id == id }) else { continue }
            let cover: [Attachment] = g.cover.map { [$0] } ?? []
            let all: [Attachment] = cover + g.shop.flatMap { $0.photos }
            let remote: [Attachment] = all.filter { n.isRemote($0.fileName) }
            for a in remote {
                guard let f = try? await n.fetchMedia(a.fileName, ext: AppModel.mediaExt(a)) else { continue }
                let path = a.fileName
                let ref = n.mediaRef(f)
                func fix(_ x: Attachment) -> Attachment {
                    guard x.fileName == path else { return x }
                    var y = x
                    y.fileName = ref
                    return y
                }
                state.groups = state.groups.map { cur -> MemoryGroup in
                    guard cur.id == id else { return cur }
                    var x = cur
                    x.cover = cur.cover.map { fix($0) }
                    x.shop = cur.shop.map { pr -> Product in
                        var y = pr
                        y.photos = pr.photos.map { fix($0) }
                        return y
                    }
                    return x
                }
            }
        }
    }

    /// Когда сообщества сверялись в последний раз (мс).
    @ObservationIgnored private var communitiesSyncedAt: Int64 = 0

    /// Сообщества с сервера: мои (где состою) и самые большие. Мои, которых
    /// сервер больше не знает (удалили, заблокировали создателя), — уходят.
    @MainActor func syncCommunities() async throws {
        let now = nowMs()
        if !serverMode || now - communitiesSyncedAt < 30_000 { return }
        communitiesSyncedAt = now
        let n = net
        let mine: [MemoryGroup] = try await n.api.myCommunities()
        let popular: [MemoryGroup] = (try? await n.api.communities()) ?? []
        var order: [Int] = []
        var byId: [Int: MemoryGroup] = [:]
        for g in mine + popular where byId[g.id] == nil {
            byId[g.id] = g
            order.append(g.id)
        }
        var s = state
        var local: [Int: MemoryGroup] = [:]
        for g in s.groups { local[g.id] = g }
        let merged: [MemoryGroup] = order.compactMap { id in byId[id].map { mergeServerGroup(local[id], $0) } }
        let base = Self.communityIdBase
        let rest: [MemoryGroup] = s.groups.filter { g in byId[g.id] == nil && !(g.id > base && g.joined) }
        s.groups = merged + rest
        if let open = s.openGroupId, !s.groups.contains(where: { $0.id == open }) { s.openGroupId = nil }
        state = s
        peopleChanged()
        await fetchGroupMedia(order)
    }

    /// Поиск сообществ на сервере — найденные добавляются в список групп.
    func searchCommunities(_ query: String) {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if !serverMode || !demoReplies || q.count < 2 { return }
        let n = net
        Task { @MainActor [weak self] in
            guard let found = try? await n.api.communities(q), let self else { return }
            let known = Set(self.state.groups.map(\.id))
            let add: [MemoryGroup] = found.filter { !known.contains($0.id) }.map { self.mergeServerGroup(nil, $0) }
            self.state.groups += add
            await self.fetchGroupMedia(found.map(\.id))
        }
    }

    /// Открыли сообщество: свежие сведения и записи (свои ещё не ушедшие — сверху).
    @MainActor func loadCommunity(_ id: Int) async {
        let n = net
        let srv: MemoryGroup
        do {
            srv = try await n.api.community(id)
        } catch {
            // Группы больше нет (удалили или создатель недоступен)
            if NetError.of(error).code == 404 { dropGroup(id) }
            return
        }
        let page = try? await n.api.communityPosts(id, nil, limit: 50)
        let blocked = state.blocked
        let posts: [Post]? = page.map { withLocalMedia($0.items.filter { !blocked.contains($0.author.id) }) }
        state.groups = state.groups.map { cur -> MemoryGroup in
            guard cur.id == id else { return cur }
            var merged = mergeServerGroup(cur, srv)
            if let posts {
                // Свои ещё не ушедшие — сверху; уже ушедшие пришли с сервера
                let pending: [Post] = cur.posts.filter { !$0.outboxKey.isEmpty && n.outbox.get($0.outboxKey) != nil }
                merged.posts = Self.distinct(pending + posts)
            }
            return merged
        }
        peopleChanged()
        await fetchGroupMedia([id])
    }

    /// Группы больше нет на сервере — убрать и закрыть.
    private func dropGroup(_ id: Int) {
        var s = state
        s.groups.removeAll { $0.id == id }
        if s.openGroupId == id {
            s.openGroupId = nil
            s.groupSettingsOpen = false
        }
        state = s
    }

    // MARK: Витрина, сведения и оформление группы

    /// Подробное описание, сайт и контакты своей группы. Ссылка без схемы получает https://.
    func updateGroupInfo(_ groupId: Int, _ info: GroupInfo) {
        func clip(_ s: String, _ n: Int) -> String { String(s.trimmingCharacters(in: .whitespacesAndNewlines).prefix(n)) }
        var clean = GroupInfo(
            about: clip(info.about, 2000),
            website: String(normalizeUrl(info.website).prefix(200)),
            phone: clip(info.phone, 40),
            email: clip(info.email, 80),
            address: clip(info.address, 160),
            hours: clip(info.hours, 80)
        )
        // Телефон, почта, адрес и часы — в Бизнесе. Без него прежние контакты остаются как были
        if !has(.groupContacts) {
            let old = state.groups.first { $0.id == groupId }?.info ?? GroupInfo()
            if clean.phone != old.phone || clean.email != old.email || clean.address != old.address || clean.hours != old.hours {
                require(.groupContacts)
            }
            clean.phone = old.phone
            clean.email = old.email
            clean.address = old.address
            clean.hours = old.hours
        }
        let saved = clean
        updateOwnGroup(groupId) { $0.info = saved }
    }

    /// Фон страницы своей группы; nil — как везде.
    func setGroupBackdrop(_ groupId: Int, _ backdrop: Backdrop?) {
        // Фон страницы группы — Бизнес; убрать фон можно всегда
        // Тот же фон, что уже стоит (меняют только затемнение), — можно и без подписки
        let current = state.groups.first { $0.id == groupId }?.backdrop
        if let b = backdrop, !(b.style == current?.style && b.photo == current?.photo), !require(.groupBackdrop) { return }
        let before = backdropPhotos()
        updateOwnGroup(groupId) { $0.backdrop = backdrop }
        // Своё фото фона, которое больше нигде не стоит, — удалить копию
        dropBackdropPhotos(before)
    }

    func setGroupAccent(_ groupId: Int, _ accent: GroupAccent) {
        updateOwnGroup(groupId) { $0.accent = accent.id }
    }

    /// Добавить или изменить товар своей группы. Ответ — текст ошибки или nil.
    /// Новый товар — первым в витрине.
    @discardableResult
    func saveProduct(_ groupId: Int, _ product: Product) -> String? {
        let title = product.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if title.isEmpty { return t("Добавьте название товара") }
        if product.price < 0 { return t("Цена не может быть отрицательной") }
        // Бесплатно — до 10 товаров; изменить уже добавленные можно всегда
        let shop = state.groups.first { $0.id == groupId }?.shop ?? []
        if product.id == 0 && shop.count >= Premium.freeProducts && !require(.shopUnlimited) {
            return tf("Бесплатно — до %s товаров. Больше — в Memory+ Бизнес", Premium.freeProducts)
        }
        var clean = product
        if clean.id == 0 { clean.id = newId() }
        clean.title = String(title.prefix(80))
        clean.description = String(product.description.trimmingCharacters(in: .whitespacesAndNewlines).prefix(2000))
        clean.category = String(product.category.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
        clean.url = String(normalizeUrl(product.url).prefix(300))
        clean.photos = Array(product.photos.prefix(Self.maxProductPhotos))
        if clean.seed == 0 { clean.seed = Int(nextId % 97) + 1 }
        let saved = clean
        updateOwnGroup(groupId) { g in
            if let i = g.shop.firstIndex(where: { $0.id == saved.id }) {
                g.shop[i] = saved
            } else {
                g.shop.insert(saved, at: 0)
            }
        }
        return nil
    }

    func deleteProduct(_ groupId: Int, _ productId: Int64) {
        updateOwnGroup(groupId) { $0.shop.removeAll { $0.id == productId } }
    }

    /// Переставить товар на одно место выше (-1) или ниже (+1).
    func moveProduct(_ groupId: Int, _ productId: Int64, _ delta: Int) {
        updateOwnGroup(groupId) { g in
            guard let i = g.shop.firstIndex(where: { $0.id == productId }) else { return }
            let j = i + delta
            guard g.shop.indices.contains(j) else { return }
            let item = g.shop.remove(at: i)
            g.shop.insert(item, at: j)
        }
    }

    func findProduct(_ groupId: Int, _ productId: Int64) -> Product? {
        state.findProduct(groupId, productId)
    }

    /// «Написать продавцу»: переписка с создателем группы и сообщение с
    /// товаром. Своя группа — некому писать (nil). Ответ — номер переписки.
    @discardableResult
    func askSeller(_ groupId: Int, _ productId: Int64, text: String = "") -> Int? {
        guard let group = state.groups.first(where: { $0.id == groupId }), !group.mine,
              let product = group.shop.first(where: { $0.id == productId }),
              let seller = Demo.person(group.ownerId), !state.blocked.contains(seller.id) else { return nil }
        let chatId: Int
        if let existing = state.chats.first(where: { $0.peer.id == seller.id }) {
            chatId = existing.id
        } else {
            chatId = (state.chats.map(\.id).max() ?? 0) + 1
            state.chats.insert(Chat(id: chatId, peer: seller, messages: []), at: 0)
        }
        let ref = ProductRef(groupId: groupId, productId: product.id, title: product.title, price: product.price,
                             photo: product.photos.first?.fileName ?? "", seed: product.seed)
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let question = trimmed.isEmpty ? tf("Здравствуйте! Интересует «%s». Он в наличии?", product.title) : trimmed
        append(chatId, Message(id: newId(), fromMe: true, text: question, time: Self.now(), product: ref))
        openChat(chatId)
        if demoReplies {
            let inStock = product.inStock
            later(2.5, 6) { model in
                let reply = inStock
                    ? t("Здравствуйте! Да, в наличии. Могу отправить сегодня — напишите город и как удобнее получить.")
                    : t("Здравствуйте! Сейчас нет в наличии, сделаю под заказ за неделю. Подходит?")
                model.append(chatId, Message(id: model.newId(), fromMe: false, text: reply, time: Self.now()))
                if let chat = model.state.chats.first(where: { $0.id == chatId }), !chat.muted, model.state.openChatId != chatId {
                    model.notify(Nudges.message(chat.peer, reply, chatId: chatId))
                }
            }
        }
        return chatId
    }

    /// Открыть товар из сообщения: группа с витриной и сам товар.
    /// Товар убрали — открывать нечего (false; иначе «назад» съест нажатие впустую).
    @discardableResult
    func openProduct(_ groupId: Int, _ productId: Int64) -> Bool {
        guard findProduct(groupId, productId) != nil else { return false }
        state.openChatId = nil
        state.openPersonId = nil
        state.personSection = nil
        state.returnToChatId = nil
        state.tab = .groups
        state.openGroupId = groupId
        state.groupSettingsOpen = false
        state.openProduct = ProductKey(groupId: groupId, productId: productId)
        return true
    }

    func closeProduct() {
        state.openProduct = nil
    }

    func showProduct(_ groupId: Int, _ productId: Int64) {
        state.openProduct = ProductKey(groupId: groupId, productId: productId)
    }

    /// Вступить или выйти. Из своей группы выйти нельзя — её можно только удалить.
    func toggleGroup(_ groupId: Int) {
        state.groups = state.groups.map { group in
            var g = group
            if g.id == groupId && !g.mine {
                g.members += g.joined ? -1 : 1
                g.joined.toggle()
            }
            return g
        }
        guard let g = state.groups.first(where: { $0.id == groupId }) else { return }
        if isServerGroup(groupId) && !g.mine {
            net.queueCall(g.joined ? "PUT" : "DELETE", "/v1/communities/\(groupId)/join", coalesce: "join:\(groupId)")
            kickNet()
        }
    }

    /// Отключить или включить уведомления группы.
    func toggleGroupMute(_ groupId: Int) {
        state.groups = state.groups.map { group in
            var g = group
            if g.id == groupId { g.muted.toggle() }
            return g
        }
    }

    /// Новая группа: создатель сразу в ней. Ошибка — текст для экрана, nil — успех.
    @discardableResult
    func createGroup(name: String, description: String, topic: String) -> String? {
        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if title.count < 3 { return t("Название — от 3 символов") }
        if title.count > 40 { return t("Название — не длиннее 40 символов") }
        if state.groups.contains(where: { $0.name.lowercased() == title.lowercased() }) {
            return tf("Группа «%s» уже есть", title)
        }
        let cleanTopic = topic.trimmingCharacters(in: .whitespaces)
        // С сервером: группа создаётся там (нужна сеть) и приходит с его номером
        if serverMode {
            createCommunity(title, description, cleanTopic)
            return nil
        }
        let base = Self.communityIdBase
        let id = (state.groups.map(\.id).filter { $0 <= base }.max() ?? 0) + 1
        let group = MemoryGroup(
            id: id, name: title,
            description: description.trimmingCharacters(in: .whitespacesAndNewlines),
            topic: cleanTopic.isEmpty ? (groupTopics.last ?? t("Другое")) : cleanTopic,
            members: 1, seed: 100 + id, joined: true, mine: true
        )
        state.groups.insert(group, at: 0)
        openGroup(id)
        return nil
    }

    /// Сообщество на сервере: создаётся там и открывается с его номером.
    private func createCommunity(_ title: String, _ description: String, _ topic: String) {
        let about = String(description.trimmingCharacters(in: .whitespacesAndNewlines).prefix(500))
        let seed = 100 + Int.random(in: 0..<900)
        let theme: String = topic.isEmpty ? (groupTopics.last ?? "Другое") : topic
        let draft = MemoryGroup(id: 0, name: title, description: about, topic: theme, members: 1, seed: seed, joined: true, mine: true)
        let n = net
        Task { @MainActor [weak self] in
            let g: MemoryGroup
            do {
                g = try await n.api.createCommunity(draft, key: n.newKey())
            } catch {
                let offline = NetError.of(error).kind == .offline
                self?.state.notice = offline ? t("Группа не создана — нет сети") : t("Группа не создана — попробуйте позже")
                return
            }
            guard let self else { return }
            let merged = self.mergeServerGroup(nil, g)
            self.state.groups = [merged] + self.state.groups.filter { $0.id != g.id }
            self.openGroup(g.id)
        }
    }

    func deleteGroup(_ groupId: Int) {
        if let g = state.groups.first(where: { $0.id == groupId && $0.mine }), isServerGroup(groupId) {
            // Записи, что ещё не ушли, — не нужны: группы больше нет
            for p in g.posts where !p.outboxKey.isEmpty { net.discard(p.outboxKey) }
            net.queueCall("DELETE", "/v1/communities/\(groupId)")
            refreshNetCounters()
            kickNet()
        }
        state.groups.removeAll { $0.id == groupId && $0.mine }
        state.openGroupId = nil
        state.groupSettingsOpen = false
    }

    /// Запись в группе — для участников (или только для создателя, если он
    /// так решил): текст и вложения — фото, видео, документы, музыка.
    func postInGroup(_ groupId: Int, _ text: String, media: [Attachment] = [], poll: PollDraft? = nil) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let built = poll.flatMap { $0.build(newId()) }
        if trimmed.isEmpty && media.isEmpty && built == nil { return }
        guard let g0 = state.groups.first(where: { $0.id == groupId }) else { return }
        if !g0.joined || (g0.onlyOwnerPosts && !g0.mine) { return }
        var post = Post(id: newId(), author: state.me, text: trimmed, minutesAgo: 0,
                        media: Array(media.prefix(Self.maxMedia)), createdAt: clock(), poll: built)
        // Сообщество на сервере — через очередь, как своя запись
        let server = isServerGroup(groupId)
        if server { post.outboxKey = net.queueGroupPost(groupId, post) }
        state.groups = state.groups.map { group in
            var g = group
            if g.id == groupId { g.posts.insert(post, at: 0) }
            return g
        }
        media.filter(\.isGif).forEach(rememberGif)
        if server {
            refreshNetCounters()
            kickNet()
        }
    }

    // MARK: - Опросы

    /// Своя ли запись — у своих опросов есть «Завершить».
    func isMine(_ post: Post) -> Bool { post.author.id == state.me.id }

    /// Изменить опрос записи — в ленте или в группе.
    private func updatePostPoll(_ postId: Int64, _ change: (Poll) -> Poll) {
        updatePosts(postId) { p in
            if let poll = p.poll { p.poll = change(poll) }
        }
    }

    private func updateMessagePoll(_ chatId: Int, _ pollId: Int64, _ change: (Poll) -> Poll) {
        updateChat(chatId) { c in
            c.messages = c.messages.map { m in
                var m = m
                if let poll = m.poll, poll.id == pollId { m.poll = change(poll) }
                return m
            }
        }
    }

    /// Голос в опросе записи (ленты или группы).
    func votePost(_ postId: Int64, _ option: Int) { updatePostPoll(postId) { $0.vote(option) } }

    /// Голос в опросе сообщения.
    func voteMessage(_ chatId: Int, _ pollId: Int64, _ option: Int) { updateMessagePoll(chatId, pollId) { $0.vote(option) } }

    /// Закрыть свой опрос: голосовать больше нельзя, итоги видны всем.
    func closePostPoll(_ postId: Int64) { updatePostPoll(postId) { $0.close() } }

    func closeMessagePoll(_ chatId: Int, _ pollId: Int64) { updateMessagePoll(chatId, pollId) { $0.close() } }

    // MARK: - Гифки, коллекции стикеров, фоны

    /// Отправленная гифка — в «Недавние» (до 30, новые первыми).
    func rememberGif(_ gif: Attachment) {
        guard gif.isGif else { return }
        let name = gif.name.isEmpty ? gif.fileName : gif.name
        state.recentGifs = Array(([gif] + state.recentGifs.filter { !($0.name.isEmpty == false && $0.name == name) }).prefix(30))
    }

    /// Новая коллекция стикеров; nil — пустое имя или такая уже есть.
    @discardableResult
    func createStickerPack(_ name: String) -> StickerPack? {
        let n = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(30))
        if n.isEmpty || state.stickerPacks.contains(where: { $0.name.lowercased() == n.lowercased() }) { return nil }
        // Бесплатно — две коллекции
        if state.stickerPacks.count >= Premium.freePacks && !require(.stickerPacks) { return nil }
        let pack = StickerPack(id: "pack-" + String(UUID().uuidString.prefix(8)).lowercased(), name: n)
        state.stickerPacks.append(pack)
        return pack
    }

    func renameStickerPack(_ id: String, _ name: String) {
        let n = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(30))
        if n.isEmpty { return }
        state.stickerPacks = state.stickerPacks.map { p in
            var p = p
            if p.id == id { p.name = n }
            return p
        }
    }

    /// Удалить коллекцию: стикеры остаются, просто без коллекции.
    func deleteStickerPack(_ id: String) {
        state.stickerPacks.removeAll { $0.id == id }
        state.stickers = state.stickers.map { s in
            var s = s
            if s.packId == id { s.packId = "" }
            return s
        }
    }

    func moveSticker(_ stickerId: String, _ packId: String) {
        state.stickers = state.stickers.map { s in
            var s = s
            if s.id == stickerId { s.packId = packId }
            return s
        }
    }

    /// Общий фон переписок.
    func setBackdrop(_ backdrop: Backdrop) {
        // Бесплатно — четыре фона; остальные и своё фото — Memory+
        // Тот же фон, что уже стоит (меняют только затемнение), — можно и без подписки
        let same = backdrop.style == state.backdrop.style && backdrop.photo == state.backdrop.photo
        if !Premium.freeBackdrops.contains(backdrop.kind) && !same && !require(.backdrops) { return }
        let before = backdropPhotos()
        state.backdrop = backdrop
        dropBackdropPhotos(before)
    }

    /// Свой фон у переписки; nil — как у всех.
    func setChatBackdrop(_ chatId: Int, _ backdrop: Backdrop?) {
        // Свой фон у переписки — Memory+; вернуть «как у всех» можно всегда
        // Тот же фон, что уже стоит у переписки (меняют только затемнение), — можно и без подписки
        let current = state.chats.first { $0.id == chatId }?.backdrop
        if let b = backdrop, !(b.style == current?.style && b.photo == current?.photo), !require(.chatBackdrop) { return }
        let before = backdropPhotos()
        updateChat(chatId) { $0.backdrop = backdrop }
        dropBackdropPhotos(before)
    }

    /// Свои фото фонов, которые сейчас где-то стоят: общий фон, фоны переписок и страниц групп.
    private func backdropPhotos() -> Set<String> {
        Set(([state.backdrop] + state.chats.compactMap(\.backdrop) + state.groups.compactMap(\.backdrop))
            .map(\.photo).filter { !$0.isEmpty })
    }

    /// Своё фото фона, которое больше нигде не стоит, — удалить копию.
    private func dropBackdropPhotos(_ before: Set<String>) {
        for name in before.subtracting(backdropPhotos()) {
            try? FileManager.default.removeItem(at: MediaFiles.directory.appendingPathComponent(name))
        }
    }

    /// Поделиться местом в переписке.
    func sendPlace(_ chatId: Int, _ at: LatLon, title: String = "") {
        send(chatId, "", place: SharedPlace(lat: at.lat, lon: at.lon,
                                            title: String(title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80))))
    }

    func toggleGroupPostLike(_ groupId: Int, _ postId: Int64) {
        state.groups = state.groups.map { group in
            var g = group
            if g.id == groupId { g.posts = g.posts.map { Self.toggled($0, postId) } }
            return g
        }
        let group = state.groups.first { $0.id == groupId }
        guard let p = group?.posts.first(where: { $0.id == postId }) else { return }
        if isServerPost(postId) && p.outboxKey.isEmpty {
            net.queueLike(postId, liked: p.liked)
            kickNet()
        }
    }

    // MARK: - Профиль

    /// Вошедший человек: его имя и логин — в профиле и в его записях.
    func setAccount(username: String, displayName: String, info: ProfileInfo = ProfileInfo()) {
        var me = state.me
        me.name = displayName
        me.handle = username
        me.bio = info.bio
        me.city = info.city
        me.birthday = info.birthday
        me.website = info.website
        me.interests = info.interests
        me.avatar = info.avatar
        applyMe(me)
        ensurePersonal()
    }

    /// После выхода состояние сбрасывается: следующий вошедший не увидит чужие черновики и переписку.
    func reset() {
        detachNet()
        lifeTask?.cancel()
        lifeTask = nil
        liveTask?.cancel()
        liveTask = nil
        if state.myLive != nil || state.watchingLiveId != nil { liveTransport.leave() }
        acceptTasks.values.forEach { $0.cancel() }
        acceptTasks = [:]
        // Вышли из аккаунта посреди звонка — звонок кладётся
        callTask?.cancel()
        callTask = nil
        if state.call != nil { callTransport.hangUp() }
        state = UiState()
    }

    func updateProfile(name: String, info: ProfileInfo) {
        let newName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if newName.isEmpty { return }
        var me = state.me
        me.name = newName
        me.bio = info.bio.trimmingCharacters(in: .whitespacesAndNewlines)
        me.city = info.city.trimmingCharacters(in: .whitespacesAndNewlines)
        me.birthday = info.birthday.trimmingCharacters(in: .whitespacesAndNewlines)
        me.website = info.website.trimmingCharacters(in: .whitespacesAndNewlines)
        me.interests = info.interests
        me.avatar = info.avatar
        applyMe(me)
        pushProfile()
    }

    /// Своё фото в профиле; "" — вернуть аватар из букв.
    func setAvatar(_ fileName: String) {
        var me = state.me
        me.avatar = fileName
        applyMe(me)
    }

    /// Сведения профиля как есть сейчас — чтобы сохранить их в аккаунт.
    func profileInfo() -> ProfileInfo {
        let me = state.me
        return ProfileInfo(bio: me.bio, city: me.city, birthday: me.birthday, website: me.website,
                           interests: me.interests, avatar: me.avatar ?? "")
    }

    func setNotifications(_ notifications: Notifications) {
        state.notifications = notifications
    }

    /// Заявки в друзья от закрытости профиля не зависят — ждут ответа как есть.
    func setPrivacy(_ privacy: Privacy) {
        state.privacy = privacy
        pushProfile()
    }

    /// В чёрный список: записи, комментарии и сообщения человека больше не
    /// видны, он уходит из друзей, заявки с обеих сторон снимаются. Себя
    /// заблокировать нельзя.
    func block(_ userId: Int) {
        if userId == state.me.id { return }
        acceptTasks.removeValue(forKey: userId)?.cancel()
        state.blocked.insert(userId)
        state.following.remove(userId)
        state.followRequests.removeAll { $0 == userId }
        state.sentRequests.remove(userId)
        state.closeFriends.remove(userId)
        // Человек с сервера: блокировка на сервере — подписки в обе стороны снимаются,
        // он больше не видит ваши записи, истории и комментарии и не может написать
        if isServerPerson(userId) {
            net.queueCall("PUT", "/v1/users/\(userId)/block", coalesce: "block:\(userId)")
            pushCloseFriends()
            kickNet()
        }
    }

    func unblock(_ userId: Int) {
        state.blocked.remove(userId)
        if isServerPerson(userId) {
            net.queueCall("DELETE", "/v1/users/\(userId)/block", coalesce: "block:\(userId)")
            kickNet()
        }
    }

    // MARK: - Жалобы и документы

    /// Сколько жалоб держим в очереди до отправки.
    static let maxReports = 200

    /// Открыть выбор причины жалобы.
    func startReport(_ target: ReportTarget) {
        state.reporting = target
    }

    func reportPost(_ post: Post) {
        startReport(ReportTarget(kind: .post, id: post.id, authorId: post.author.id, authorName: post.author.name,
                                 preview: String(post.text.prefix(80))))
    }

    func reportPrism(_ prism: Prism) {
        startReport(ReportTarget(kind: .prism, id: prism.id, authorId: prism.author.id, authorName: prism.author.name,
                                 preview: String(prism.caption.prefix(80))))
    }

    func reportComment(_ comment: Comment) {
        startReport(ReportTarget(kind: .comment, id: comment.id, authorId: comment.author.id, authorName: comment.author.name,
                                 preview: String(comment.text.prefix(80))))
    }

    /// На свои сообщения не жалуются.
    func reportMessage(_ chatId: Int, _ message: Message) {
        guard let peer = state.chats.first(where: { $0.id == chatId })?.peer, !message.fromMe else { return }
        reportedSentAt[message.id] = message.sentAt
        startReport(ReportTarget(kind: .message, id: message.id, authorId: peer.id, authorName: peer.name,
                                 chatId: chatId, preview: String(previewOf(message).prefix(80))))
    }

    func reportPerson(_ user: User) {
        startReport(ReportTarget(kind: .person, id: Int64(user.id), authorId: user.id, authorName: user.name,
                                 preview: "@" + user.handle))
    }

    func cancelReport() {
        state.reporting = nil
    }

    /// Жалоба: в очередь модераторам и сразу скрыть у себя то, на что
    /// пожаловались. block — заодно заблокировать автора.
    func report(_ target: ReportTarget, _ reason: ReportReason, note: String = "", block: Bool = false) {
        let text = String(note.trimmingCharacters(in: .whitespacesAndNewlines).prefix(500))
        let entry = Report(id: newId(), target: target, reason: reason, note: text, createdAt: clock())
        var s = state
        s.reports = Array((s.reports + [entry]).suffix(Self.maxReports))
        s.reporting = nil
        switch target.kind {
        case .comment:
            s.reportedComments.insert(target.id)
        case .post:
            s.posts.removeAll { $0.id == target.id }
            s.olderFeed.removeAll { $0.id == target.id }
            s.explore.removeAll { $0.id == target.id }
            s.groups = s.groups.map { group in
                var g = group
                g.posts.removeAll { $0.id == target.id }
                return g
            }
            if s.commentsPostId == target.id { s.commentsPostId = nil }
        case .prism:
            s.prisms.removeAll { $0.id == target.id }
            if s.commentsPrismId == target.id { s.commentsPrismId = nil }
        case .message:
            s.chats = s.chats.map { chat in
                guard chat.id == target.chatId else { return chat }
                var c = chat
                c.messages.removeAll { $0.id == target.id }
                if c.pinnedId == target.id { c.pinnedId = nil }
                return c
            }
        case .person:
            break
        }
        state = s
        if target.kind == .post {
            feedPager?.drop(target.id)
            explorePager?.drop(target.id)
        }
        sendReport(target, reason, note: note)
        if block && target.authorId != 0 && target.authorId != state.me.id {
            self.block(target.authorId)
        }
    }

    /// Жалоба — модераторам на сервер (только на то, что пришло с сервера:
    /// на демо-людей жаловаться некому). У записей и комментариев сервер знает
    /// их номер; у сообщений и PRISM модератор увидит preview.
    /// Время сервера у сообщений, на которые жалуются (номер на телефоне → sentAt).
    @ObservationIgnored private var reportedSentAt: [Int64: Int64] = [:]

    private func sendReport(_ target: ReportTarget, _ reason: ReportReason, note: String) {
        if !serverMode || !isServerPerson(target.authorId) { return }
        let onServer = target.id >= Self.serverIdBase
        let kind: String
        switch target.kind {
        case .post:
            if !onServer { return }
            kind = "post"
        // Сервер проверит сам, есть ли такой комментарий
        case .comment: kind = "comment"
        case .prism: kind = "prism"
        case .message: kind = "message"
        case .person: kind = "person"
        }
        var body: JSONObject = [:]
        body["kind"] = kind
        body["target"] = target.id
        body["author"] = target.authorId
        body["reason"] = reason.id
        body["note"] = String(note.trimmingCharacters(in: .whitespacesAndNewlines).prefix(500))
        body["preview"] = String(target.preview.prefix(300))
        // Сообщение сервер найдёт сам — по переписке и времени сервера; автор и текст будут его, а не со слов
        if target.kind == .message {
            body["chat"] = target.chatId
            body["sentAt"] = reportedSentAt[target.id] ?? 0
        }
        net.queueCall("POST", "/v1/reports", body: body)
        kickNet()
    }

    func openLegal(_ doc: LegalDoc) {
        state.legalDoc = doc
    }

    func closeLegal() {
        state.legalDoc = nil
    }

    /// Свои записи и комментарии показывают новое имя.
    private func applyMe(_ me: User) {
        state.applyMe(me)
    }

    // MARK: - Уведомления и итоги

    /// Куда уходят персональные уведомления. MemoryApp показывает их
    /// системным уведомлением, когда приложение свёрнуто, а пока оно
    /// открыто — плашкой сверху (state.banner).
    @ObservationIgnored var onNudge: ((Nudge) -> Void)?

    /// Отправить уведомление, если такой раздел не выключен в настройках.
    func notify(_ nudge: Nudge) {
        guard Nudges.allowed(nudge, state.notifications) else { return }
        if let onNudge { onNudge(nudge) } else { state.banner = nudge }
    }

    func showBanner(_ nudge: Nudge) { state.banner = nudge }

    func dismissBanner() { state.banner = nil }

    /// Нажатие на уведомление: туда, о чём оно.
    func openNudge(_ nudge: Nudge) {
        dismissBanner()
        switch nudge.target {
        case .post:
            if let post = state.findPost(nudge.targetId), post.author.id == state.me.id {
                openProfileSection(.posts)
            } else {
                selectTab(.feed)
            }
        case .group:
            selectTab(.groups)
            openGroup(Int(nudge.targetId))
        case .person:
            // Друг в эфире — сразу в эфир
            if let live = state.visibleLives.first(where: { $0.hostId == Int(nudge.targetId) }) {
                watchLive(live.id)
            } else {
                openPerson(Int(nudge.targetId))
            }
        case .chat:
            if state.chats.contains(where: { $0.id == Int(nudge.targetId) }) { openChat(Int(nudge.targetId)) } else { selectTab(.chats) }
        case .recap:
            // targetId — год × 100 + месяц; месяц 0 — итоги года
            let year = Int(nudge.targetId / 100)
            let month = Int(nudge.targetId % 100)
            let now = Calendar.current.dateComponents([.year, .month], from: Date())
            let thisYear = now.year ?? year
            let thisMonth = now.month ?? month
            if year == 0 {
                openRecap(.month)
            } else if month == 0 {
                openRecap(.year, back: max(0, thisYear - year))
            } else {
                openRecap(.month, back: max(0, (thisYear * 12 + thisMonth) - (year * 12 + month)))
            }
        case .requests:
            openProfileSection(.requests)
        case .capsules:
            openProfileSection(.capsules)
        case .prism:
            selectTab(.prism)
            if state.prisms.contains(where: { $0.id == nudge.targetId }) { state.prismStartId = nudge.targetId }
        case .together:
            selectTab(.together)
            let sections = TogetherSection.allCases
            let index = Int(nudge.targetId)
            if sections.indices.contains(index) { selectTogetherSection(sections[index]) }
        }
    }

    /// Итоги месяца или года; back — на сколько периодов назад от текущего.
    func openRecap(_ period: RecapPeriod, back: Int = 0) {
        openProfileSection(.recap)
        state.recapPeriod = period
        state.recapBack = back
    }

    func setRecapPeriod(_ period: RecapPeriod) {
        state.recapPeriod = period
        state.recapBack = 0
    }

    func setRecapBack(_ back: Int) {
        // Бесплатно — текущий и прошлый период; дальше в прошлое — Memory+
        if back > Premium.freeRecapBack && back > state.recapBack && !require(.recapHistory) { return }
        state.recapBack = max(0, back)
    }

    /// Итоги за период.
    func recap(_ period: RecapPeriod, year: Int, month: Int) -> Recap {
        Recap.compute(me: state.me, posts: state.posts, prisms: state.prisms, period: period, year: year, month: month, witnessed: state.witnessed)
    }

    /// В начале месяца — уведомление об итогах прошлого (если было что
    /// считать), в январе — ещё и об итогах года. Один раз на период.
    func checkRecapReady(today: Date = Date()) {
        let previous = Recap.previousMonth(today)
        var list = [recap(.month, year: previous.year, month: previous.month)]
        let c = Calendar.current.dateComponents([.year, .month], from: today)
        if c.month == 1 { list.append(recap(.year, year: (c.year ?? 2026) - 1, month: 0)) }
        for r in list where !state.recapNotified.contains(r.key) && !r.empty {
            state.recapNotified.insert(r.key)
            notify(Nudges.recap(r))
        }
    }

    @ObservationIgnored private var lifeTask: Task<Void, Never>?

    /// Жизнь вокруг, пока нет сервера: друзья отмечают чек-ины, в группы
    /// приходят люди, вашим записям ставят «нравится», приходят заявки в
    /// друзья. Каждое событие — с персональным уведомлением.
    func startDemoLife() {
        guard lifeTask == nil else { return }
        // Заявки, отправленные до перезапуска, тоже дождутся ответа
        state.sentRequests.forEach { scheduleAcceptance($0) }
        lifeTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 25_000_000_000)
            while !Task.isCancelled {
                guard let self else { return }
                var rng = SystemRandomNumberGenerator()
                self.demoEvent(using: &rng)
                try? await Task.sleep(nanoseconds: UInt64.random(in: 35_000_000_000...75_000_000_000))
                if Task.isCancelled { return }
                self.togetherEvent(using: &rng)
                try? await Task.sleep(nanoseconds: UInt64.random(in: 35_000_000_000...75_000_000_000))
                if Task.isCancelled { return }
                self.socialEvent(using: &rng)
                try? await Task.sleep(nanoseconds: UInt64.random(in: 35_000_000_000...75_000_000_000))
            }
        }
    }

    /// Всё, что вы сами писали, — чтобы понять, что вы обсуждали.
    func myTexts() -> [String] {
        let meId = state.me.id
        let all: [Post] = state.posts + state.groups.flatMap(\.posts)
        var texts: [String] = []
        for post in all {
            if post.author.id == meId { texts.append(post.text) }
            for c in post.commentList where c.author.id == meId { texts.append(c.text) }
        }
        for prism in state.prisms {
            for c in prism.commentList where c.author.id == meId { texts.append(c.text) }
        }
        for chat in state.chats {
            for m in chat.messages where m.fromMe { texts.append(m.text) }
        }
        return texts
    }

    /// Ваши километры за текущий месяц — для «не отставайте».
    private func myKmThisMonth() -> Double {
        let now = Calendar.current.dateComponents([.year, .month], from: clock())
        return state.posts.filter { p in
            guard p.author.id == state.me.id, let d = p.createdAt else { return false }
            let c = Calendar.current.dateComponents([.year, .month], from: d)
            return c.year == now.year && c.month == now.month
        }
        .compactMap(\.checkIn).filter { isKilometers($0.unit) }.reduce(0) { $0 + $1.amount }
    }

    /// Одно событие демо-жизни. Отдельно от цикла — чтобы проверять в тестах.
    func demoEvent<G: RandomNumberGenerator>(using rng: inout G) {
        let friends = state.friends.filter { !state.blocked.contains($0.id) }
        let joined = state.groups.filter { $0.joined && !$0.muted }
        let mine = state.myPosts
        let requesters = Demo.people.filter { p in
            !state.blocked.contains(p.id) && !state.followRequests.contains(p.id) && !state.following.contains(p.id) && !state.sentRequests.contains(p.id)
                && !declined.contains(p.id)
        }
        var options: [Int] = []
        if !friends.isEmpty { options += [0, 0, 0, 0] }
        if !joined.isEmpty { options += [1, 1] }
        if !mine.isEmpty { options += [2, 2] }
        if !requesters.isEmpty { options.append(3) }
        if !friends.isEmpty { options.append(4) }
        if !friends.isEmpty { options += [5, 5] }
        if !mine.isEmpty && !friends.isEmpty { options.append(6) }
        if !friends.isEmpty && state.call == nil { options.append(7) }
        // Пишет незнакомый — в «Запросы»; пишут в группе
        let hasDemo = net.demo != nil
        let groupChats: [Chat] = state.chats.filter(\.isGroup)
        if !requesters.isEmpty && hasDemo { options.append(8) }
        if !groupChats.isEmpty && hasDemo { options += [9, 9] }
        guard let pick = options.randomElement(using: &rng) else { return }
        switch pick {
        case 0:
            friendCheckIn(friends.randomElement(using: &rng)!, using: &rng)
        case 1:
            let group = joined.randomElement(using: &rng)!
            let name = Demo.newcomers.randomElement(using: &rng)!
            let person = User(id: 500 + Int.random(in: 0..<1000, using: &rng), name: name,
                              handle: name.lowercased().replacingOccurrences(of: " ", with: "."),
                              hue: Double.random(in: 0..<1, using: &rng))
            state.groups = state.groups.map { g in
                var g = g
                if g.id == group.id { g.members += 1 }
                return g
            }
            if group.mine { record(.groupJoin, person, targetId: Int64(group.id), preview: group.name) }
            notify(Nudges.groupMember(group, person))
        case 2:
            let post = mine.randomElement(using: &rng)!
            let fans = Demo.people.filter { !state.blocked.contains($0.id) }
            let fan = fans.randomElement(using: &rng)!
            if Int.random(in: 0..<3, using: &rng) == 0 {
                // Иногда — не «нравится», а комментарий, порой с упоминанием
                demoComment(post, fan, using: &rng)
            } else {
                state.posts = state.posts.map { p in
                    var p = p
                    if p.id == post.id { p.likes += 1 }
                    return p
                }
                record(.like, fan, targetId: post.id, preview: post.text)
                notify(Nudges.liked(fan, post))
            }
        case 3:
            receiveFriendRequest(requesters.randomElement(using: &rng)!.id)
        case 4:
            friendGoesLive(friends.randomElement(using: &rng)!, using: &rng)
        case 5:
            storyEvent(friends.randomElement(using: &rng)!, using: &rng)
        case 6:
            // Друг репостнул вашу запись
            let post = mine.randomElement(using: &rng)!
            let fan = friends.randomElement(using: &rng)!
            state.posts = state.posts.map { p in
                var p = p
                if p.id == post.id { p.reposts += 1 }
                return p
            }
            record(.repost, fan, targetId: post.id, preview: post.text)
        case 7:
            let friend = friends.randomElement(using: &rng)!
            incomingCall(friend.id, video: Bool.random(using: &rng))
        case 8:
            let stranger = requesters.randomElement(using: &rng)!
            let text = Demo.strangerTexts.randomElement(using: &rng)!
            demoDeliver(Self.strangerChatBase + stranger.id, stranger.id, text, afterMs: 0)
        default:
            let group = groupChats.randomElement(using: &rng)!
            let meId = state.me.id
            let blocked = state.blocked
            let others: [Int] = (group.group?.memberIds ?? []).filter { $0 != meId && !blocked.contains($0) }
            guard let who = others.randomElement(using: &rng) else { return }
            net.demo?.realtime?.schedule(.typing(chatId: group.id, userId: who, on: true), afterMs: 0)
            let reply = Demo.replies.randomElement(using: &rng)!
            demoDeliver(group.id, who, reply, afterMs: 2_500)
        }
    }

    /// Демо: сервер «присылает» сообщение по живому каналу.
    private func demoDeliver(_ chatId: Int, _ authorId: Int, _ text: String, afterMs: Int64) {
        guard let d = net.demo else { return }
        var m = Message(id: 0, fromMe: false, text: text, time: Self.now())
        m.authorId = authorId
        d.deliver(chatId, ApiCodec(me: state.me).messageJson(m), afterMs: afterMs)
    }

    /// Друг отметил чек-ин: запись в ленте и уведомление — с тем, что вы обсуждали.
    private func friendCheckIn<G: RandomNumberGenerator>(_ friend: User, using rng: inout G) {
        let texts = myTexts()
        let kinds = ["movie", "movie", "series", "book", "run", "bike", "walk", "coffee", "place", "concert"]
        let kind = kinds.randomElement(using: &rng)!
        guard let activity = checkInActivities.first(where: { $0.id == kind }) else { return }
        func pick(_ list: [String]) -> String {
            // Что вы обсуждали — в приоритете: ради этого и уведомление
            let talked = list.filter { Nudges.discussed($0, texts) }
            if !talked.isEmpty && Double.random(in: 0..<1, using: &rng) < 0.75 { return talked.randomElement(using: &rng)! }
            return list.randomElement(using: &rng)!
        }
        let subject: String
        switch kind {
        case "movie": subject = pick(Demo.movies)
        case "series": subject = pick(Demo.series)
        case "book": subject = pick(Demo.books)
        case "coffee", "place": subject = pick(Demo.places)
        case "concert": subject = pick(["Сплин", "Мумий Тролль", "Земфира", "Би-2"])
        default: subject = pick(["Набережная", "Парк", "Вокруг дома"])
        }
        let amount: Double
        switch kind {
        case "run": amount = Double(3 + Int.random(in: 0..<10, using: &rng))
        case "bike": amount = Double(10 + Int.random(in: 0..<30, using: &rng))
        case "walk": amount = Double(2 + Int.random(in: 0..<8, using: &rng))
        case "book": amount = Double(20 + Int.random(in: 0..<80, using: &rng))
        default: amount = 0
        }
        let c = activity.checkIn(subject, amount)
        let id = newId()
        state.posts.insert(Post(id: id, author: friend, text: "", minutesAgo: 0, likes: Int.random(in: 0..<6, using: &rng), createdAt: clock(), checkIn: c), at: 0)
        notify(Nudges.friendCheckIn(friend, c, discussed: Nudges.discussed(subject, texts), myKm: myKmThisMonth(), postId: id))
    }

    /// Ещё одна демо-жизнь: голоса в ваших опросах, новый PRISM друга,
    /// место от друга в переписке. Голоса приходят только в открытые опросы.
    func socialEvent<G: RandomNumberGenerator>(using rng: inout G) {
        let s = state
        let friends = Demo.people.filter { !s.blocked.contains($0.id) }
        if friends.isEmpty { return }
        let myPolls = (s.posts + s.groups.flatMap(\.posts)).filter { $0.author.id == s.me.id && $0.poll?.closed == false }
        let pick = myPolls.isEmpty ? 1 + Int.random(in: 0..<2, using: &rng) : Int.random(in: 0..<3, using: &rng)
        switch pick {
        case 0:
            let post = myPolls[Int.random(in: 0..<myPolls.count, using: &rng)]
            guard let poll = post.poll else { return }
            let added = 1 + Int.random(in: 0..<4, using: &rng)
            var votes: [Int: Int] = [:]
            for _ in 0..<added { votes[Int.random(in: 0..<poll.options.count, using: &rng), default: 0] += 1 }
            updatePostPoll(post.id) { $0.addVotes(votes) }
            record(.pollVotes, nil, targetId: post.id, preview: poll.question, count: added)
            let groupId = s.groups.first { g in g.posts.contains { $0.id == post.id } }?.id
            notify(Nudges.pollVotes(poll.question, added, postId: post.id, groupId: groupId))
        case 1:
            let friend = friends[Int.random(in: 0..<friends.count, using: &rng)]
            let captions = ["Огни ночного города", "Закат над рекой", "Первый снег", "Звёзды над крышей", "Кофе и дождь"]
            let prism = Prism(
                id: newId(), author: friend, caption: t(captions[Int.random(in: 0..<captions.count, using: &rng)]),
                music: tf("Оригинальный звук · %s", friend.name), seed: Int.random(in: 0..<1000, using: &rng),
                likes: Int.random(in: 0..<40, using: &rng), comments: 0, createdAt: clock()
            )
            state.prisms.insert(prism, at: 0)
            notify(Nudges.prismPublished(friend, prism))
        default:
            let chats = s.chats.filter { !s.blocked.contains($0.peer.id) && !$0.muted }
            guard let chat = chats.randomElement(using: &rng) else { return }
            let here = s.together.anchor.offset(east: Double.random(in: -900..<900, using: &rng), north: Double.random(in: -900..<900, using: &rng))
            append(chat.id, Message(id: newId(), fromMe: false, text: t("Я тут, подходи"), time: Self.now(),
                                    place: SharedPlace(lat: here.lat, lon: here.lon, title: t("Я здесь"))))
            if s.openChatId != chat.id { notify(Nudges.placeShared(chat.peer, chatId: chat.id)) }
        }
    }

    // MARK: - Вместе

    func selectTogetherSection(_ section: TogetherSection) {
        state.togetherSection = section
    }

    /// Изменить состояние «Вместе»; nil из правила — ничего не меняется. true — изменилось.
    @discardableResult
    private func together(_ change: (TogetherState) -> TogetherState?) -> Bool {
        guard let next = change(state.together) else { return false }
        state.together = next
        return true
    }

    private var meId: Int { state.me.id }

    /// Позже, в демо: ответ «с той стороны». В тестах не срабатывает.
    private func later(_ from: Double, _ to: Double, _ block: @escaping (AppModel) -> Void) {
        guard demoReplies else { return }
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(Double.random(in: from...to) * 1_000_000_000))
            guard let self else { return }
            block(self)
        }
    }

    /// Сообщение человеку от вашего имени — без открытия переписки: так
    /// договорённость об обмене или вылазке остаётся в чате.
    private func messageTo(_ userId: Int, _ text: String) {
        guard let person = Demo.person(userId) else { return }
        let chatId: Int
        if let existing = state.chats.first(where: { $0.peer.id == userId }) {
            chatId = existing.id
        } else {
            chatId = (state.chats.map(\.id).max() ?? 0) + 1
            state.chats.insert(Chat(id: chatId, peer: person, messages: []), at: 0)
        }
        append(chatId, Message(id: newId(), fromMe: true, text: text, time: Self.now()))
    }

    /// Где вы: демо-точки один раз переезжают к вам.
    func setLocation(_ here: LatLon) {
        let me = meId
        together { $0.relocate(here, meId: me) }
    }

    // MARK: Цели

    func joinGoal(_ id: String) { together { $0.joinGoal(id) } }

    func contribute(_ id: String, _ amount: Double) { together { $0.contribute(id, amount) } }

    // MARK: Навыки

    func addSkill(teach: Bool, _ skill: String) { together { $0.addSkill(teach: teach, skill) } }

    func removeSkill(teach: Bool, _ skill: String) { together { $0.removeSkill(teach: teach, skill) } }

    /// Предложить обмен. give — чему научите вы, get — чему научат вас (""
    /// — ничему). nil — предложено; иначе — что не так (не хватает часов).
    @discardableResult
    func proposeDeal(_ personId: Int, give: String, get: String, minutes: Int) -> String? {
        let id = newId()
        let now = clock()
        let ok = together { $0.propose(id: id, personId: personId, give: give, get: get, minutes: minutes, now: now) }
        if !ok {
            return give.isEmpty && !get.isEmpty
                ? t("Не хватает часов в банке времени — научите кого-нибудь сами")
                : t("Выберите, чему учите или чему хотите научиться")
        }
        let text: String
        if !give.isEmpty && !get.isEmpty {
            text = tf("Привет! Давай обмен: я научу «%s», а ты меня — «%s». По %s.", give, get, minutesTitle(minutes))
        } else if !get.isEmpty {
            text = tf("Привет! Научишь меня «%s»? %s — расплачусь часами из банка времени.", get, minutesTitle(minutes))
        } else {
            text = tf("Привет! Могу научить «%s» — %s.", give, minutesTitle(minutes))
        }
        messageTo(personId, text)
        // В демо человек соглашается через полминуты
        later(15, 40) { model in
            guard let deal = model.state.together.deals.first(where: { $0.id == id }), deal.status == .proposed else { return }
            model.together { $0.setDeal(id, .agreed) }
            if let person = Demo.person(personId) { model.notify(Nudges.dealAgreed(person, deal)) }
        }
        return nil
    }

    func setDeal(_ id: Int64, _ status: DealStatus) { together { $0.setDeal(id, status) } }

    // MARK: Дневники

    @discardableResult
    func startJourney(emoji: String, title: String, days: Int) -> Bool {
        let id = newId()
        let me = meId
        let now = clock()
        return together { $0.startJourney(id: id, me: me, emoji: emoji, title: title, days: days, now: now) }
    }

    func addJourneyEntry(_ journeyId: Int64, text: String, media: [Attachment]) {
        let entryId = newId()
        let now = clock()
        together { $0.addEntry(journeyId, entryId: entryId, text: text, media: media, now: now) }
        // В демо к новой записи приходит совет
        later(20, 60) { model in
            var rng = SystemRandomNumberGenerator()
            model.demoTip(journeyId, entryId, using: &rng)
        }
    }

    private func demoTip<G: RandomNumberGenerator>(_ journeyId: Int64, _ entryId: Int64, using rng: inout G) {
        guard let journey = state.together.journeys.first(where: { $0.id == journeyId }),
              let entry = journey.entries.first(where: { $0.id == entryId }),
              let adviser = Demo.people.filter({ !state.blocked.contains($0.id) && $0.id != journey.authorId }).randomElement(using: &rng),
              let advice = TogetherDemo.tips.randomElement(using: &rng) else { return }
        let tip = Tip(id: newId(), authorId: adviser.id, text: advice, createdAt: clock())
        together { $0.addTip(journeyId, entryId, tip) }
        notify(Nudges.tipReceived(adviser, journey, day: entry.day))
    }

    func addTip(_ journeyId: Int64, _ entryId: Int64, _ text: String) {
        let tip = Tip(id: newId(), authorId: meId, text: String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(500)), createdAt: clock())
        together { $0.addTip(journeyId, entryId, tip) }
    }

    func toggleHelpful(_ journeyId: Int64, _ entryId: Int64, _ tipId: Int64) {
        together { $0.toggleHelpful(journeyId, entryId, tipId) }
    }

    // MARK: Миссии

    func joinMission(_ id: String) { together { $0.joinMission(id) } }

    func addFind(_ missionId: String, note: String, at: LatLon, photo: Attachment?) {
        // Маршрут, который открывают километры, до них закрыт
        if state.together.missions.first(where: { $0.id == missionId })?.locked(state.movedKm) == true { return }
        let find = MissionFind(id: newId(), authorId: meId, note: String(note.trimmingCharacters(in: .whitespacesAndNewlines).prefix(200)),
                               at: at, photo: photo, createdAt: clock())
        together { $0.addFind(missionId, find) }
    }

    /// Своя миссия района — право за пять находок. nil — создана; иначе что не так.
    @discardableResult
    func createMission(emoji: String, title: String, description: String, target: Int) -> String? {
        if !state.unlocked(.ownMission) { return Unlock.ownMission.how }
        func clip(_ s: String, _ n: Int) -> String { String(s.trimmingCharacters(in: .whitespacesAndNewlines).prefix(n)) }
        if clip(title, 60).isEmpty { return t("Назовите миссию") }
        let mission = Mission(id: "own-\(newId())", emoji: emoji, title: clip(title, 60), description: clip(description, 300),
                              target: target, authorId: meId)
        let ok = together { $0.createMission(mission) }
        return ok ? nil : t("Не получилось — попробуйте другое название")
    }

    /// Своя общая цель — право за вклад в две чужие. nil — создана.
    @discardableResult
    func createGoal(emoji: String, title: String, description: String, unit: String, target: Double) -> String? {
        if !state.unlocked(.ownGoal) { return Unlock.ownGoal.how }
        func clip(_ s: String, _ n: Int) -> String { String(s.trimmingCharacters(in: .whitespacesAndNewlines).prefix(n)) }
        if clip(title, 60).isEmpty || clip(unit, 12).isEmpty { return t("Укажите название и единицу") }
        if target <= 0 { return t("Сколько нужно собрать?") }
        let goal = CommunityGoal(id: "own-\(newId())", emoji: emoji, title: clip(title, 60), description: clip(description, 300),
                                 unit: clip(unit, 12), target: target, total: 0, participants: 1, metric: .other, authorId: meId)
        let ok = together { $0.createGoal(goal) }
        return ok ? nil : t("Не получилось — попробуйте другое название")
    }

    // MARK: Клады

    @discardableResult
    func hideCache(title: String, hint: String, difficulty: Int, size: String, at: LatLon) -> Bool {
        // Прятать — право: сначала найдите три чужих (Unlock.hideCache)
        if !state.unlocked(.hideCache) { return false }
        let id = newId()
        let cache = GeoCache(
            id: id, authorId: meId,
            title: String(title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(60)),
            hint: String(hint.trimmingCharacters(in: .whitespacesAndNewlines).prefix(300)),
            at: at, difficulty: min(5, max(1, difficulty)), size: size, createdAt: clock()
        )
        let ok = together { $0.hideCache(cache) }
        // В демо ваш клад кто-нибудь находит
        if ok {
            later(60, 180) { model in
                guard let finder = Demo.people.filter({ !model.state.blocked.contains($0.id) }).randomElement(),
                      model.state.together.caches.contains(where: { $0.id == id }) else { return }
                let log = CacheLog(id: model.newId(), authorId: finder.id, text: t("Нашёл! Отличное место."), createdAt: model.clock())
                model.state.together.caches = model.state.together.caches.map { c in
                    var c = c
                    if c.id == id { c.logs.append(log) }
                    return c
                }
                if let found = model.state.together.caches.first(where: { $0.id == id }) {
                    model.notify(Nudges.cacheFound(finder, found))
                }
            }
        }
        return ok
    }

    /// true — отметились; false — вы далеко или уже нашли.
    @discardableResult
    func findCache(_ id: Int64, text: String, here: LatLon?) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let log = CacheLog(id: newId(), authorId: meId, text: String((trimmed.isEmpty ? t("Нашёл!") : trimmed).prefix(300)), createdAt: clock())
        return together { $0.findCache(id, log, here: here) }
    }

    // MARK: Вылазки

    @discardableResult
    func createOuting(emoji: String, title: String, description: String, place: String, startsAt: Date, capacity: Int, at: LatLon?) -> Bool {
        let id = newId()
        let me = meId
        func clip(_ s: String, _ n: Int) -> String { String(s.trimmingCharacters(in: .whitespacesAndNewlines).prefix(n)) }
        let outing = Outing(id: id, organizerId: me, emoji: emoji, title: clip(title, 60), description: clip(description, 500),
                            place: clip(place, 80), startsAt: startsAt, capacity: capacity, participants: [me], at: at)
        let ok = together { $0.createOuting(outing) }
        // В демо к вылазке присоединяются
        if ok {
            later(30, 90) { model in
                guard let current = model.state.together.outings.first(where: { $0.id == id }), !current.full,
                      let guest = Demo.people.first(where: { !current.participants.contains($0.id) && !model.state.blocked.contains($0.id) })
                else { return }
                model.state.together.outings = model.state.together.outings.map { o in
                    var o = o
                    if o.id == id && !o.full { o.participants.append(guest.id) }
                    return o
                }
                model.notify(Nudges.outingJoined(guest, current))
            }
        }
        return ok
    }

    func toggleOuting(_ id: Int64) {
        let me = meId
        together { $0.toggleOuting(id, me: me) }
    }

    func cancelOuting(_ id: Int64) {
        let me = meId
        together { $0.cancelOuting(id, me: me) }
    }

    // MARK: Рисунок

    /// Новый рисунок; ответ — его номер, nil — пустая тема.
    @discardableResult
    func startDrawing(title: String, turns: Int) -> Int64? {
        let id = newId()
        let me = meId
        let now = clock()
        let ok = together { $0.startDrawing(id: id, title: title, turns: turns, me: me, now: now) }
        return ok ? id : nil
    }

    /// Свой ход: передать дальше. В демо друг дорисует и вернёт.
    func drawTurn(_ id: Int64, strokes: [DrawStroke], passTo: Int?) {
        let me = meId
        together { $0.drawTurn(id, me: me, strokes: strokes, passTo: passTo) }
        guard let drawing = state.together.drawings.first(where: { $0.id == id }),
              let friendId = drawing.waitingFor, friendId != me else { return }
        later(20, 50) { model in
            guard let friend = Demo.person(friendId) else { return }
            let colors: [UInt32] = [0xBC92CD, 0x8CC4FF, 0xFF9EDE, 0xFFD86B, 0x7BE0B0]
            var random = SeededRandom(Int(model.clock().timeIntervalSince1970 * 1000))
            let color = colors[random.nextInt(colors.count)]
            let strokes = TogetherDemo.demoStrokes(&random, color: color)
            model.together { $0.drawTurn(id, me: friendId, strokes: strokes, passTo: me) }
            if let updated = model.state.together.drawings.first(where: { $0.id == id }) {
                model.notify(Nudges.drawingTurn(friend, updated))
            }
        }
    }

    // MARK: Обмен

    @discardableResult
    func addShare(kind: ShareKind, title: String, description: String, photo: Attachment?) -> Bool {
        let me = meId
        let item = ShareItem(
            id: newId(), kind: kind,
            title: String(title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80)),
            description: String(description.trimmingCharacters(in: .whitespacesAndNewlines).prefix(500)),
            ownerId: me, holderId: me, photo: photo, createdAt: clock()
        )
        return together { $0.addShare(item) }
    }

    /// Попросить книгу или семена. В демо владелец передаёт через полминуты.
    func requestShare(_ id: Int64) {
        let me = meId
        together { $0.requestShare(id, me: me) }
        guard let item = state.together.shares.first(where: { $0.id == id }), item.requestedBy == me else { return }
        messageTo(item.holderId, tf("Привет! Можно мне «%s»? Заберу, когда удобно.", item.title))
        later(15, 45) { model in
            guard let current = model.state.together.shares.first(where: { $0.id == id }),
                  current.status == .requested, current.requestedBy == me,
                  let giver = Demo.person(current.holderId) else { return }
            model.together { $0.handOver(id, to: me) }
            model.notify(Nudges.shareHanded(giver, current))
        }
    }

    func handOver(_ id: Int64, to: Int) {
        together { $0.handOver(id, to: to) }
    }

    func offerHelp(_ id: Int64) {
        let me = meId
        together { $0.offerHelp(id, me: me) }
        if let item = state.together.shares.first(where: { $0.id == id }) {
            messageTo(item.ownerId, tf("Привет! Могу помочь починить «%s». Когда удобно?", item.title))
        }
    }

    func markFixed(_ id: Int64) { together { $0.markFixed(id) } }

    /// Событие «Вместе» в демо: шкалы растут, к вашим вещам и записям приходят люди.
    func togetherEvent<G: RandomNumberGenerator>(using rng: inout G) {
        // Общие шкалы растут всегда — сообщество не спит
        var goals = state.together.goals
        for i in goals.indices {
            let step = goals[i].target * (0.0002 + Double.random(in: 0..<1, using: &rng) * 0.0008)
            goals[i].total = min(goals[i].target, goals[i].total + step)
            goals[i].participants += Int.random(in: 0..<4, using: &rng)
        }
        state.together.goals = goals
        let me = meId
        let people = Demo.people.filter { !state.blocked.contains($0.id) }
        let myEntries: [(Int64, Int64)] = state.together.journeys.filter { $0.authorId == me }
            .flatMap { j in j.entries.map { (j.id, $0.id) } }
        let myShares = state.together.shares.filter { $0.holderId == me && $0.status == .available && $0.kind != .repair }
        var options: [Int] = []
        if !myEntries.isEmpty { options.append(0) }
        if !myShares.isEmpty { options.append(1) }
        guard !people.isEmpty, let pick = options.randomElement(using: &rng) else { return }
        if pick == 0 {
            guard let pair = myEntries.randomElement(using: &rng) else { return }
            demoTip(pair.0, pair.1, using: &rng)
        } else {
            guard let item = myShares.randomElement(using: &rng), let asker = people.randomElement(using: &rng) else { return }
            state.together.shares = state.together.shares.map { x in
                var x = x
                if x.id == item.id {
                    x.status = .requested
                    x.requestedBy = asker.id
                }
                return x
            }
            notify(Nudges.shareRequested(asker, item))
        }
    }

    // MARK: - Сохранение

    /// То, что сохраняется на телефоне между запусками (см. StateStore).
    func snapshot() -> Snapshot {
        var snap = baseSnapshot()
        snap.people = Directory.entries()
        return snap
    }

    private func baseSnapshot() -> Snapshot {
        Snapshot(
            posts: state.posts, chats: state.chats, groups: state.groups, prisms: state.prisms,
            following: state.following, notifications: state.notifications.all, nextId: nextId,
            notify: state.notifications, privacy: state.privacy, blocked: state.blocked,
            tracks: state.tracks, playlists: state.playlists, reportedComments: state.reportedComments,
            stickers: state.stickers, profilePins: state.profilePins,
            checkInTemplates: state.checkInTemplates, followRequests: state.followRequests,
            sentRequests: state.sentRequests,
            recapNotified: state.recapNotified, together: state.together,
            shelfMarks: state.shelfMarks, dismissedRecs: state.dismissedRecs, growth: state.growth,
            invitedBy: state.invitedBy, memorySeen: state.memorySeen,
            stickerPacks: state.stickerPacks, backdrop: state.backdrop, recentGifs: state.recentGifs,
            reports: state.reports,
            guideRead: state.guideRead.sorted(), guideHidden: state.guideHidden,
            subscription: state.subscription,
            activity: LossyList(state.activity), activitySeen: state.activitySeen,
            searchHistory: state.searchHistory,
            stories: state.stories, seenStories: state.seenStories, closeFriends: state.closeFriends,
            highlights: state.highlights, callLog: state.callLog, witnessed: state.witnessed,
            drafts: state.drafts,
            feedSeenAt: state.feedSeenAt,
            capsules: state.capsules,
            seriesKnown: state.seriesKnown,
            transcripts: state.transcripts,
            feedChoice: state.feedChoice,
            customFeeds: state.customFeeds,
            myMoment: state.myMoment
        )
    }

    /// Вернуть сохранённое состояние после входа. Свои записи и
    /// комментарии получают текущее имя и сведения из профиля.
    func restore(_ snapshot: Snapshot) {
        // Справочник — до записей: авторы с сервера не станут «Неизвестными»
        Directory.restore(snapshot.people)
        nextId = max(nextId, snapshot.nextId)
        var s = state
        s.posts = snapshot.posts
        s.chats = snapshot.chats.map { chat in
            var c = chat
            c.typing = false
            c.typingIds = []
            return c
        }
        // Демо-группы из старого сохранения получают витрину и сведения из новых демо-данных
        s.groups = snapshot.groups.map { saved in
            guard let demo = Demo.groups.first(where: { $0.id == saved.id }), !saved.mine, saved.ownerId == 0, demo.ownerId != 0 else { return saved }
            var g = saved
            g.ownerId = demo.ownerId
            g.info = demo.info
            g.shop = demo.shop
            g.accent = demo.accent
            g.backdrop = demo.backdrop
            return g
        }
        s.prisms = snapshot.prisms
        // following — друзья; старые «одобренные подписчики» — тоже друзья
        let friends = snapshot.following.union(snapshot.approvedFollowers ?? [])
        s.following = friends.subtracting([s.me.id])
        // Старый файл: только общий выключатель уведомлений
        s.notifications = snapshot.notify ?? Notifications(all: snapshot.notifications)
        s.privacy = snapshot.privacy ?? Privacy()
        s.blocked = (snapshot.blocked ?? []).subtracting([s.me.id])
        s.tracks = snapshot.tracks ?? []
        s.playlists = snapshot.playlists ?? []
        s.reportedComments = snapshot.reportedComments ?? []
        s.stickers = snapshot.stickers ?? []
        s.profilePins = snapshot.profilePins ?? []
        s.checkInTemplates = snapshot.checkInTemplates ?? []
        let meId = s.me.id
        s.followRequests = (snapshot.followRequests ?? []).filter { !friends.contains($0) && $0 != meId }
        s.sentRequests = (snapshot.sentRequests ?? []).subtracting(friends).subtracting([meId])
        s.recapNotified = snapshot.recapNotified ?? []
        let demo = s.together
        s.together = snapshot.together.map { $0.withNewDemo(demo) } ?? demo
        let savedMarks = snapshot.shelfMarks ?? []
        s.shelfMarks = savedMarks + s.shelfMarks.filter { m in !savedMarks.contains { $0.key == m.key } }
        s.dismissedRecs = snapshot.dismissedRecs ?? []
        // Повторное восстановление (аккаунт перечитан) не удваивает журнал
        let savedGrowth = snapshot.growth ?? []
        let merged = savedGrowth + s.growth.filter { !savedGrowth.contains($0) }
        s.growth = Array(merged.stableSorted { $0.at < $1.at }.suffix(growthLogLimit))
        s.invitedBy = snapshot.invitedBy ?? s.invitedBy
        s.memorySeen = snapshot.memorySeen ?? ""
        s.stickerPacks = snapshot.stickerPacks ?? []
        s.backdrop = snapshot.backdrop ?? Backdrop.default
        s.recentGifs = snapshot.recentGifs ?? []
        s.reports = snapshot.reports ?? []
        // Отметки убранных тем не считаются
        s.guideRead = Set(snapshot.guideRead ?? []).intersection(Guide.keys)
        s.guideHidden = snapshot.guideHidden ?? false
        s.subscription = snapshot.subscription ?? MemorySubscription()
        s.activity = snapshot.activity?.items ?? []
        s.activitySeen = snapshot.activitySeen ?? Date(timeIntervalSince1970: 0)
        s.searchHistory = snapshot.searchHistory ?? []
        s.stories = snapshot.stories ?? []
        s.seenStories = snapshot.seenStories ?? []
        s.closeFriends = snapshot.closeFriends ?? []
        s.highlights = snapshot.highlights ?? []
        s.callLog = snapshot.callLog ?? []
        s.witnessed = snapshot.witnessed ?? []
        s.drafts = snapshot.drafts ?? []
        s.feedSeenAt = snapshot.feedSeenAt
        s.capsules = snapshot.capsules ?? []
        s.seriesKnown = snapshot.seriesKnown ?? [:]
        s.transcripts = snapshot.transcripts ?? [:]
        s.feedChoice = snapshot.feedChoice ?? FeedChoice.friends.key
        s.customFeeds = snapshot.customFeeds ?? []
        s.myMoment = snapshot.myMoment
        s.feedMark = snapshot.feedSeenAt
        s.feedShowSeen = false
        s.applyMe(s.me)
        state = s
        refreshPlan()
        ensurePersonal()
    }

    private static func toggled(_ post: Post, _ postId: Int64) -> Post {
        guard post.id == postId else { return post }
        var p = post
        p.likes += p.liked ? -1 : 1
        p.liked.toggle()
        return p
    }

    /// Переключить «нравится» у комментария с номером commentId.
    private static func flipLike(_ comment: Comment, _ commentId: Int64) -> Comment {
        guard comment.id == commentId else { return comment }
        var c = comment
        c.likes = max(0, c.likes + (c.liked ? -1 : 1))
        c.liked.toggle()
        return c
    }

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    private static func now() -> String { timeFormatter.string(from: Date()) }
}
