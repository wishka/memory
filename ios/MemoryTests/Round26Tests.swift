import XCTest
@testable import Memory

/// Раунд 26: вход на сервер с плашки, модерация (жалобы и блокировки на
/// сервере), удаление аккаунта и смена пароля и на сервере. Здесь — то, что
/// проверяется без сервера. Те же проверки, что Round26Test на Android.
final class Round26Tests: XCTestCase {
    private var clock = TestClock(Date(timeIntervalSince1970: 1_800_000_000))

    /// Часы сети — в мс, как у Android.
    private var now: Int64 { Json.ms(clock.now) }

    override func setUp() {
        super.setUp()
        L10n.shared.setLanguage(.ru)
        L10n.shared.systemLanguage = "ru"
        clock = TestClock(Date(timeIntervalSince1970: 1_800_000_000))
    }

    private func makeModel() -> AppModel {
        let clock = self.clock
        return AppModel(clock: { clock.now }, demoReplies: false)
    }

    private func isOk(_ r: AuthResult) -> Bool {
        if case .ok = r { return true }
        return false
    }

    func testCheckChangeDoesNotChangePassword() {
        let store = MemoryStore()
        let ms = now
        let auth = LocalAuth(store: store, clock: { ms }, iterations: 1_000)
        XCTAssertTrue(isOk(auth.register(username: "anna", displayName: "Анна", password: "secret12", repeatPassword: "secret12")))
        let wrong = auth.checkChange(username: "anna", current: "wrong", new: "newpass12", repeatPassword: "newpass12")
        XCTAssertEqual("Текущий пароль не подходит", wrong)
        let mismatch = auth.checkChange(username: "anna", current: "secret12", new: "newpass12", repeatPassword: "other")
        XCTAssertEqual("Пароли не совпадают", mismatch)
        XCTAssertNil(auth.checkChange(username: "anna", current: "secret12", new: "newpass12", repeatPassword: "newpass12"))
        // Проверка ничего не поменяла: старый пароль по-прежнему подходит
        XCTAssertTrue(auth.checkPasswordOf("anna", "secret12"))
        XCTAssertNil(auth.changePassword(username: "anna", current: "secret12", new: "newpass12", repeatPassword: "newpass12"))
        XCTAssertTrue(auth.checkPasswordOf("anna", "newpass12"))
    }

    @MainActor
    func testDemoHasNoServerThings() async {
        let vm = makeModel()
        XCTAssertFalse(vm.state.serverMode)
        // С демо-сервером удалять и менять на сервере нечего
        let deleted = await vm.deleteOnServer("x")
        XCTAssertNil(deleted)
        let changed = await vm.changeServerPassword("x", "y")
        XCTAssertNil(changed)
        // Жалоба на демо-человека остаётся на телефоне: в очередь сети ничего не уходит
        let before = vm.state.outboxCount
        let p = Demo.posts[0]
        let target = ReportTarget(kind: .post, id: p.id, authorId: p.author.id, authorName: p.author.name, preview: p.text)
        vm.report(target, .spam)
        XCTAssertEqual(before, vm.state.outboxCount)
        XCTAssertEqual(1, vm.state.reports.count)
    }
}

/// Раунд 27: сообщества, PRISM и «Актуальное» на сервере. Здесь — то, что
/// проверяется без сервера. Те же проверки, что Round27Test на Android.
final class Round27Tests: XCTestCase {
    private var clock = TestClock(Date(timeIntervalSince1970: 1_800_000_000))

    override func setUp() {
        super.setUp()
        L10n.shared.setLanguage(.ru)
        L10n.shared.systemLanguage = "ru"
        clock = TestClock(Date(timeIntervalSince1970: 1_800_000_000))
    }

    private func ms() -> () -> Int64 {
        let clock = self.clock
        return { Json.ms(clock.now) }
    }

    private let codec = ApiCodec(me: Demo.me)

    func testGroupAndPrismSurviveJson() throws {
        let cover = Attachment(id: "c1", kind: .photo, fileName: "/v1/uploads/abc")
        var g = MemoryGroup(id: 50_000_007, name: "Читатели", description: "о книгах", topic: "Книги", members: 3, seed: 7, joined: true)
        g.cover = cover
        g.info = GroupInfo(website: "https://ex.am")
        g.shop = [Product(id: 1, title: "Книга", price: 1500, photos: [cover])]
        g.accent = "mint"
        let back = try XCTUnwrap(codec.groupOf(codec.groupJson(g)))
        XCTAssertEqual(g, back)
        var p = Prism(id: 10_000_001, author: Demo.me, caption: "Закат", music: "трек", seed: 3, likes: 1, comments: 0)
        p.video = Attachment(id: "v1", kind: .video, fileName: "/v1/uploads/v")
        p.createdAt = clock.now
        XCTAssertEqual(p, codec.prismOf(codec.prismJson(p)))
    }

    func testCommunityBodyKeepsOnlyWhatServerStores() {
        let net = Net.demo(clock: ms(), me: { Demo.me })
        var g = MemoryGroup(id: 50_000_007, name: "Читатели", description: "о книгах", topic: "Книги", members: 3, seed: 7, joined: true, mine: true)
        g.ownerId = 1
        g.posts = [Post(id: 1, author: Demo.me, text: "x", minutesAgo: 0)]
        let body = net.api.communityBody(g)
        for k in ["posts", "members", "joined", "mine", "muted", "ownerId", "id"] {
            XCTAssertNil(body[k], k)
        }
        XCTAssertEqual("Читатели", Json.string(body, "name"))
        XCTAssertEqual("о книгах", Json.string(body, "description"))
    }

    func testCommunityPhotosUploadOnce() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let local = dir.appendingPathComponent("cover.jpg")
        try Data(count: 10).write(to: local)
        let net = Net.demo(clock: ms(), me: { Demo.me })
        // Файл с сервера — второй раз не загружается; свой новый — загружается
        XCTAssertEqual("/v1/uploads/abc", net.remoteFor("/v1/uploads/abc"))
        XCTAssertNil(net.remoteFor(local.path))
        var g = MemoryGroup(id: 50_000_007, name: "Читатели", description: "", topic: "Книги", members: 1, seed: 7, mine: true)
        g.cover = Attachment(id: "c1", kind: .photo, fileName: local.path)
        let old = Attachment(id: "p1", kind: .photo, fileName: "/v1/uploads/old")
        g.shop = [Product(id: 1, title: "Книга", photos: [old])]
        let key = net.queueCommunity(g)
        let jobs: [String] = net.uploads.all().filter { $0.owner == key }.map(\.attachmentId)
        XCTAssertEqual(["c1"], jobs)
        let op = try XCTUnwrap(net.outbox.get(key))
        XCTAssertEqual(50_000_007, op.target)
        let payload = try XCTUnwrap(Json.parse(op.payload))
        XCTAssertTrue(Json.objects(payload, "posts").isEmpty)
        try? FileManager.default.removeItem(at: dir)
    }

    func testPersonPostsShowOnTheirPage() {
        let person = Demo.people[0]
        let theirs = Post(id: 10_000_123, author: person, text: "с сервера", minutesAgo: 0)
        var s = UiState()
        s.posts = []
        s.personPosts = [person.id: [theirs]]
        XCTAssertEqual([theirs], s.postsOf(person.id))
        XCTAssertEqual(theirs, s.findPost(theirs.id))
    }

    func testDemoGroupsKeepSmallIds() throws {
        let clock = self.clock
        let vm = AppModel(clock: { clock.now }, demoReplies: false)
        XCTAssertNil(vm.createGroup(name: "Новая группа", description: "", topic: "Книги"))
        let g = try XCTUnwrap(vm.state.groups.first { $0.name == "Новая группа" })
        XCTAssertTrue(g.id <= AppModel.communityIdBase)
        XCTAssertTrue(g.mine && g.joined)
    }

    func testCommunitySavesGoInOrder() async {
        let clock = self.clock
        let outbox = Outbox(cache: MemoryCache(), clock: { Json.ms(clock.now) })
        outbox.enqueue(OutboxOp(key: "a", kind: .saveCommunity, target: 50_000_007, payload: "{}"))
        clock.now = clock.now.addingTimeInterval(0.001)
        outbox.enqueue(OutboxOp(key: "b", kind: .saveCommunity, target: 50_000_007, payload: "{}"))
        outbox.enqueue(OutboxOp(key: "c", kind: .saveCommunity, target: 50_000_008, payload: "{}"))
        var sent: [String] = []
        // «a» ждёт загрузку фото — «b» той же группы не обгоняет, другая группа уходит
        _ = await outbox.flush(ready: { $0.key != "a" }, failedDeps: { _ in false }, send: { _ in nil },
                               onSent: { op, _ in sent.append(op.key) }, onFailed: { _, _ in })
        XCTAssertEqual(["c"], sent)
        _ = await outbox.flush(ready: { _ in true }, failedDeps: { _ in false }, send: { _ in nil },
                               onSent: { op, _ in sent.append(op.key) }, onFailed: { _, _ in })
        XCTAssertEqual(["c", "a", "b"], sent)
    }

    func testDiscardedPendingPostNeverLeaves() {
        let net = Net.demo(clock: ms(), me: { Demo.me })
        let key = net.queuePost(Post(id: 5, author: Demo.me, text: "передумаю", minutesAgo: 0))
        net.discard(key)
        XCTAssertNil(net.outbox.get(key))
    }
}

/// Раунд 29: «Личное» — переписка с самим собой. Без сервера. Те же проверки, что Round29Test на Android.
final class Round29Tests: XCTestCase {
    private var clock = TestClock(Date(timeIntervalSince1970: 1_800_000_000))

    override func setUp() {
        super.setUp()
        L10n.shared.setLanguage(.ru)
        L10n.shared.systemLanguage = "ru"
        clock = TestClock(Date(timeIntervalSince1970: 1_800_000_000))
    }

    private func makeVM() -> AppModel {
        let clock = self.clock
        let model = AppModel(clock: { clock.now }, demoReplies: false)
        model.setAccount(username: "anna", displayName: "Анна")
        return model
    }

    private func personal(_ vm: AppModel) throws -> Chat {
        let list = vm.state.chats.filter { $0.personal }
        XCTAssertEqual(1, list.count)
        return try XCTUnwrap(list.first)
    }

    func testEveryoneHasPersonal() throws {
        let vm = makeVM()
        let p = try personal(vm)
        XCTAssertEqual(personalChatId, p.id)
        XCTAssertEqual("Личное", p.shown.name)
        // Повторно — не удваивается
        vm.ensurePersonal()
        XCTAssertEqual(1, vm.state.chats.filter { $0.personal }.count)
        // Удалить нельзя — только очистить
        vm.send(personalChatId, "купить хлеб")
        vm.deleteChat(personalChatId)
        XCTAssertTrue(try personal(vm).messages.isEmpty)
        XCTAssertEqual(1, vm.state.chats.filter { $0.personal }.count)
    }

    func testSaveMessageAndPostToPersonal() throws {
        let vm = makeVM()
        let chat = try XCTUnwrap(vm.state.chats.first { !$0.personal && !$0.isGroup && !$0.messages.isEmpty })
        let msg = try XCTUnwrap(chat.messages.first)
        vm.saveToPersonal(chat.id, msg.id)
        let saved = try XCTUnwrap(try personal(vm).messages.last)
        XCTAssertEqual(msg.text, saved.text)
        XCTAssertTrue(saved.fromMe)
        XCTAssertNotNil(saved.forwardedFrom)
        // Переписка не открылась — только подсказка
        XCTAssertNil(vm.state.openChatId)
        XCTAssertEqual("Сохранено в «Личное»", vm.state.notice)
        let post = try XCTUnwrap(vm.state.posts.first)
        vm.savePostToPersonal(post.id)
        XCTAssertEqual(post.id, try personal(vm).messages.last?.shared?.sourceId)
    }

    func testPersonalSurvivesSaving() throws {
        let vm = makeVM()
        vm.send(personalChatId, "заметка")
        let data = try JSONEncoder().encode(vm.snapshot())
        let snap = try JSONDecoder().decode(Snapshot.self, from: data)
        let back = makeVM()
        back.restore(snap)
        XCTAssertEqual(1, back.state.chats.filter { $0.personal }.count)
        XCTAssertEqual("заметка", try personal(back).messages.last?.text)
    }
}

/// Раунд 30: запись, история и PRISM уходят в переписку и «Личное» целиком, а не ссылкой.
/// Те же проверки, что Round30Test на Android.
final class Round30Tests: XCTestCase {
    private var clock = TestClock(Date(timeIntervalSince1970: 1_800_000_000))

    override func setUp() {
        super.setUp()
        L10n.shared.setLanguage(.ru)
        L10n.shared.systemLanguage = "ru"
        clock = TestClock(Date(timeIntervalSince1970: 1_800_000_000))
    }

    private func makeVM() -> AppModel {
        let clock = self.clock
        let model = AppModel(clock: { clock.now }, demoReplies: false)
        model.setAccount(username: "anna", displayName: "Анна")
        return model
    }

    private func personal(_ vm: AppModel) throws -> Chat {
        try XCTUnwrap(vm.state.chats.first { $0.personal })
    }

    func testPostGoesWhole() throws {
        let vm = makeVM()
        let post = try XCTUnwrap(vm.state.posts.first { !$0.text.isEmpty && $0.repostOf == nil && !$0.author.closed })
        vm.openSendToChat(post.id)
        vm.sendPostToChat(post.id, personalChatId)
        let m = try XCTUnwrap(try personal(vm).messages.last)
        XCTAssertEqual(post.text, m.text)
        XCTAssertEqual(post.media.count, m.attachments.count)
        let sh = try XCTUnwrap(m.shared)
        XCTAssertEqual(SharedFrom.post, sh.kind)
        XCTAssertEqual(post.id, sh.sourceId)
        XCTAssertEqual(post.author.name, sh.authorName)
        XCTAssertNil(m.post, "не ссылка")
        XCTAssertNil(vm.state.sharingPostId)
        XCTAssertEqual("Сохранено в «Личное»", vm.state.notice)
    }

    func testCheckInAndPollTravelWithPost() throws {
        let vm = makeVM()
        var c = CheckIn(activity: "film", emoji: "🎬", title: "Смотрю фильм")
        c.subject = "Дюна"
        vm.publish("", checkIn: c, poll: PollDraft(question: "Как?", options: ["Да", "Нет"]))
        let meId = vm.state.me.id
        let post = try XCTUnwrap(vm.state.posts.first { $0.author.id == meId })
        vm.votePost(post.id, 0)
        let chat = try XCTUnwrap(vm.state.chats.first { !$0.personal && !$0.isGroup && !$0.secret })
        vm.sendPostToChat(post.id, chat.id, "смотри")
        let msgs = try XCTUnwrap(vm.state.chats.first { $0.id == chat.id }?.messages)
        XCTAssertGreaterThanOrEqual(msgs.count, 2)
        XCTAssertEqual("смотри", msgs[msgs.count - 2].text)
        let m = msgs[msgs.count - 1]
        XCTAssertEqual("Дюна", m.shared?.checkIn?.subject)
        let poll = try XCTUnwrap(m.poll)
        XCTAssertEqual("Как?", poll.question)
        XCTAssertEqual(0, poll.total, "голоса не переносятся")
        XCTAssertFalse(poll.voted)
    }

    func testClosedProfileAndForeignStoryOnlyToPersonal() throws {
        let vm = makeVM()
        let me = vm.state.me.id
        XCTAssertTrue(vm.canShareToOthers(SharedFrom.story, me, closed: false))
        XCTAssertFalse(vm.canShareToOthers(SharedFrom.story, me + 1, closed: false))
        XCTAssertFalse(vm.canShareToOthers(SharedFrom.post, me + 1, closed: true))
        XCTAssertTrue(vm.canShareToOthers(SharedFrom.post, me + 1, closed: false))
        let friend = try XCTUnwrap(vm.state.following.sorted().first)
        let story = Story(id: 77_001, authorId: friend, createdAt: clock.now.addingTimeInterval(-1), text: "закат", bg: 2)
        var snap = vm.snapshot()
        snap.stories = vm.state.stories + [story]
        vm.restore(snap)
        let chat = try XCTUnwrap(vm.state.chats.first { !$0.personal && !$0.isGroup })
        let before = chat.messages.count
        vm.sendStoryToChat(story.id, chat.id)
        XCTAssertEqual(before, vm.state.chats.first { $0.id == chat.id }?.messages.count, "чужую историю — не в переписку")
        vm.sendStoryToChat(story.id, personalChatId)
        let m = try XCTUnwrap(try personal(vm).messages.last)
        XCTAssertEqual(SharedFrom.story, m.shared?.kind)
        XCTAssertEqual(story.text, m.text)
    }

    func testPrismGoesWholeAndOpensOriginal() throws {
        let vm = makeVM()
        let p = try XCTUnwrap(vm.state.prisms.first { !$0.author.closed })
        vm.openSharePrism(p.id)
        XCTAssertEqual(p.id, vm.state.sharingPrismId)
        vm.sendPrismToChat(p.id, personalChatId)
        XCTAssertNil(vm.state.sharingPrismId)
        let sh = try XCTUnwrap(try personal(vm).messages.last?.shared)
        XCTAssertEqual(SharedFrom.prism, sh.kind)
        XCTAssertEqual(p.music, sh.music)
        vm.openShared(sh)
        XCTAssertEqual("Сохранено в «Личное»", vm.state.notice)
        var gone = sh
        gone.kind = SharedFrom.post
        gone.sourceId = 987_654_321
        vm.openShared(gone)
        XCTAssertEqual("Оригинала уже нет — копия осталась здесь", vm.state.notice)
    }

    func testSharedSurvivesSaving() throws {
        let vm = makeVM()
        let post = try XCTUnwrap(vm.state.posts.first { !$0.author.closed && $0.repostOf == nil })
        vm.savePostToPersonal(post.id)
        let data = try JSONEncoder().encode(vm.snapshot())
        let snap = try JSONDecoder().decode(Snapshot.self, from: data)
        let back = makeVM()
        back.restore(snap)
        let sh = try XCTUnwrap(try personal(back).messages.last?.shared)
        XCTAssertEqual(post.id, sh.sourceId)
        XCTAssertEqual(post.author.id, sh.authorId)
        XCTAssertEqual(post.author.name, sh.authorName)
    }

    func testSharedTravelsInApiJson() throws {
        // Сообщения ходят между Android и iPhone: тот же JSON «shared»
        let codec = ApiCodec(me: Demo.me)
        var m = Message(id: 1, fromMe: true, text: "x", time: "")
        var sh = SharedFrom(kind: SharedFrom.prism, sourceId: 5, authorId: 2, authorName: "Вера")
        sh.music = "трек"
        sh.bg = -1
        m.shared = sh
        let back = try XCTUnwrap(codec.messageOf(codec.messageJson(m)))
        XCTAssertEqual(sh, back.shared)
    }

    func testSecretChatGetsNoOpenFields() throws {
        let vm = makeVM()
        let plain = try XCTUnwrap(vm.state.chats.first { !$0.personal && !$0.isGroup })
        vm.setSecret(plain.id, true)
        let chat = try XCTUnwrap(vm.state.chats.first { $0.id == plain.id })
        XCTAssertTrue(chat.secret)
        var c = CheckIn(activity: "film", emoji: "🎬", title: "Смотрю фильм")
        c.subject = "Дюна"
        vm.publish("", checkIn: c, poll: PollDraft(question: "Как?", options: ["Да", "Нет"]))
        let meId = vm.state.me.id
        let post = try XCTUnwrap(vm.state.posts.first { $0.author.id == meId })
        vm.sendPostToChat(post.id, chat.id)
        let m = try XCTUnwrap(vm.state.chats.first { $0.id == chat.id }?.messages.last)
        XCTAssertNil(m.shared)
        XCTAssertNil(m.poll)
        XCTAssertTrue(m.text.contains("Дюна") && m.text.contains("• Да"))
    }

    func testClosedFlagComesFromServer() {
        defer { Directory.clear() }
        let o: JSONObject = ["id": 990_001, "name": "Ира", "handle": "ira", "closed": true]
        let u = Directory.remember(o)
        XCTAssertEqual(true, u?.closed)
    }
}

/// Раунд 31: корейский и японский — интерфейс, гид, звуки, документы.
/// Те же проверки, что Round31Test на Android.
final class Round31Tests: XCTestCase {
    override func setUp() {
        super.setUp()
        russian()
    }

    override func tearDown() {
        russian()
        super.tearDown()
    }

    private func russian() {
        L10n.shared.setLanguage(.ru)
        L10n.shared.systemLanguage = "ru"
    }

    private func hasHangul(_ s: String) -> Bool {
        s.unicodeScalars.contains { $0.value >= 0xAC00 && $0.value <= 0xD7A3 }
    }

    private func hasKana(_ s: String) -> Bool {
        s.unicodeScalars.contains { c in
            (c.value >= 0x3040 && c.value <= 0x30FF) || (c.value >= 0x4E00 && c.value <= 0x9FFF)
        }
    }

    /// Подстановки по порядку: %s, %d, %.1f…
    private func placeholders(_ s: String) -> [String] {
        guard let re = try? NSRegularExpression(pattern: "%(?:\\.\\d+)?[sdf]") else { return [] }
        let ns = s as NSString
        return re.matches(in: s, range: NSRange(location: 0, length: ns.length)).map { ns.substring(with: $0.range) }
    }

    private func checkDictionary(_ name: String, _ dict: [String: String], _ letters: (String) -> Bool) {
        let missing = english.keys.filter { dict[$0] == nil }
        XCTAssertTrue(missing.isEmpty, "\(name): нет перевода: \(Array(missing.prefix(5)))")
        for (ru, tr) in dict {
            // Подстановки — в том же порядке: tf() ставит их по очереди
            XCTAssertEqual(placeholders(ru), placeholders(tr), "\(name): \(ru)")
            XCTAssertEqual(ru.filter { $0 == "\n" }.count, tr.filter { $0 == "\n" }.count, "\(name): \(ru)")
            XCTAssertFalse(tr.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "\(name): \(ru)")
        }
        let native = dict.values.filter { letters($0) }.count
        XCTAssertGreaterThan(Double(native), Double(dict.count) * 0.9, name)
    }

    func testKoreanAndJapaneseCoverWholeInterface() {
        checkDictionary("ko", korean, hasHangul)
        checkDictionary("ja", japanese, hasKana)
    }

    func testLanguageChoiceAndFallback() {
        L10n.shared.setLanguage(.ko)
        XCTAssertTrue(L10n.shared.korean && L10n.shared.eastAsian)
        XCTAssertEqual(korean["Лента"], t("Лента"))
        XCTAssertTrue(hasHangul(tf("Прочитано %s из %s", 3, 10)))
        // Нет корейской строки — английская, а не русская
        XCTAssertEqual("Story", english["История§story"])
        L10n.shared.setLanguage(.ja)
        XCTAssertEqual(japanese["Лента"], t("Лента"))
        XCTAssertEqual("한국어", Lang.ko.title)
        XCTAssertEqual("日本語", Lang.ja.title)
        L10n.shared.setLanguage(.system)
        L10n.shared.systemLanguage = "ko"
        XCTAssertEqual(Lang.ko, L10n.shared.lang)
        L10n.shared.systemLanguage = "ja"
        XCTAssertEqual(Lang.ja, L10n.shared.lang)
        L10n.shared.systemLanguage = "zh"
        XCTAssertEqual(Lang.en, L10n.shared.lang)
        // Каталоги: без корейского варианта — английский
        L10n.shared.setLanguage(.ko)
        XCTAssertEqual("en", L10n.shared.pick(ru: "ru", en: "en", hy: "hy"))
        XCTAssertEqual("ko", L10n.shared.pick(ru: "ru", en: "en", hy: "hy", ko: "ko", ja: "ja"))
    }

    func testContextKeys() {
        // «История» — предмет в интересах; «История§story» — сторис
        XCTAssertEqual("История", t("История§story"))
        L10n.shared.setLanguage(.en)
        XCTAssertEqual("Story", t("История§story"))
        XCTAssertEqual("History", t("История"))
        L10n.shared.setLanguage(.ja)
        XCTAssertEqual("ストーリー", t("История§story"))
    }

    func testNumbersUnitsAndPlurals() {
        L10n.shared.setLanguage(.ko)
        XCTAssertEqual("1.2만", compact(12_345))
        XCTAssertEqual("12만", compact(123_456))
        XCTAssertEqual("1,284", compact(1_284))
        XCTAssertTrue(sizeTitle(5 * 1024 * 1024).hasSuffix("MB"))
        XCTAssertEqual("5 " + (korean["запись"] ?? ""), plural(5, "запись", "записи", "записей"))
        L10n.shared.setLanguage(.ja)
        XCTAssertEqual("120万", compact(1_200_000))
        XCTAssertTrue(L10n.shared.locale.identifier.hasPrefix("ja"))
    }

    func testGuideAndSounds() {
        let langs: [(Lang, (String) -> Bool)] = [(.ko, hasHangul), (.ja, hasKana)]
        for (lang, letters) in langs {
            L10n.shared.setLanguage(lang)
            for c in Guide.chapters {
                XCTAssertTrue(c.title.en == c.title.text || letters(c.title.text), c.id)
                for topic in c.topics {
                    for step in topic.steps { XCTAssertTrue(letters(step.text), c.key(topic)) }
                }
            }
            for sound in NotifySound.allCases { XCTAssertTrue(letters(sound.title), sound.rawValue) }
            for style in SoundStyle.allCases {
                let ok = style.title.contains { $0.isNumber } || letters(style.title)
                XCTAssertTrue(ok, style.rawValue)
            }
        }
        L10n.shared.setLanguage(.ru)
        XCTAssertFalse(Guide.search("피드").isEmpty)
    }

    func testLegalDocsInKoreanAndJapanese() {
        for doc in LegalDoc.allCases {
            XCTAssertEqual("\(doc.id).ko.md", doc.fileFor(.ko))
            XCTAssertEqual("\(doc.id).ja.md", doc.fileFor(.ja))
            L10n.shared.setLanguage(.ko)
            XCTAssertTrue(hasHangul(doc.load()), doc.id)
            L10n.shared.setLanguage(.ja)
            XCTAssertTrue(hasKana(doc.load()), doc.id)
        }
        L10n.shared.setLanguage(.ru)
    }

    func testFullWidthTagsAndMentions() {
        XCTAssertEqual(["東京", "猫"], Tags.hashtags("＃東京 と #猫"))
        XCTAssertEqual([], Tags.hashtags("#a"))
        XCTAssertEqual(["anna"], Tags.mentions("こんにちは ＠anna"))
        // В тексте тег подсвечивается тем же правилом
        let spans = Tags.spans("＃東京 #a")
        XCTAssertEqual(1, spans.count)
        XCTAssertEqual("東京", spans.first?.value)
    }

    func testGiphyLanguageAndBigNumbers() {
        L10n.shared.setLanguage(.ko)
        XCTAssertEqual("ko", Gifs.giphyLang)
        XCTAssertEqual("12,345", bigNumber(12_345))
        L10n.shared.setLanguage(.ja)
        XCTAssertEqual("ja", Gifs.giphyLang)
        L10n.shared.setLanguage(.hy)
        XCTAssertEqual("ru", Gifs.giphyLang)
        L10n.shared.setLanguage(.ru)
        XCTAssertEqual("12 345", bigNumber(12_345))
    }
}
