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

/// Чек-ин со свидетелем: отметить друзей «вместе с», подтвердить — засчитано
/// и вам. Те же проверки, что WitnessTest на Android.
final class WitnessTests: XCTestCase {
    override func setUp() {
        super.setUp()
        L10n.shared.setLanguage(.ru)
        L10n.shared.systemLanguage = "ru"
    }

    private func makeModel() -> AppModel {
        let clock = TestClock(Date(timeIntervalSince1970: 1_800_000_000))
        return AppModel(clock: { clock.now }, demoReplies: false)
    }

    func testCompanionsAreOnlyFriendsAndConfirmationIsNotTrusted() {
        let model = makeModel()
        guard let friend = model.state.following.sorted().first else { return XCTFail("нет друзей") }
        var run = activity("run")!.checkIn("Парк", 5)
        run.with = [friend, 987_654, model.state.me.id]
        run.witnessed = [friend]
        model.publish("", checkIn: run)
        let c = model.state.posts.first!.checkIn!
        XCTAssertEqual([friend], c.with)
        XCTAssertTrue(c.witnessed.isEmpty)
        XCTAssertTrue(c.waitsFor(friend))
    }

    @MainActor func testConfirmCountsForWitness() async throws {
        let model = makeModel()
        model.joinGoal("km")
        func km() -> CommunityGoal { model.state.together.goals.first { $0.id == "km" }! }
        let goalBefore = km()
        try await model.syncWitness()
        XCTAssertEqual(1, model.state.witnessRequests.count)
        let ask = model.state.witnessRequests[0]
        XCTAssertTrue(model.state.activity.contains { $0.kind == .witness && $0.targetId == ask.id })
        let before = model.state.movedKm

        model.witness(ask.id, confirm: true)
        XCTAssertTrue(model.state.witnessRequests.isEmpty)
        XCTAssertEqual(before + 6, model.state.movedKm, accuracy: 0.001)
        XCTAssertEqual(ask.id, model.state.witnessed.first?.postId)
        // 6 км — и в общую цель
        XCTAssertEqual(goalBefore.total + 6, km().total, accuracy: 0.001)
        XCTAssertEqual(goalBefore.mine + 6, km().mine, accuracy: 0.001)
        // Повтор не засчитывает дважды
        model.witness(ask.id, confirm: true)
        XCTAssertEqual(1, model.state.witnessed.count)
        // Передумали — «Не со мной»: снято
        model.witness(ask.id, confirm: false)
        XCTAssertTrue(model.state.witnessed.isEmpty)
        XCTAssertEqual(before, model.state.movedKm, accuracy: 0.001)
        // …и из общей цели — ровно столько же, участие остаётся
        XCTAssertEqual(goalBefore.total, km().total, accuracy: 0.001)
        XCTAssertEqual(goalBefore.mine, km().mine, accuracy: 0.001)
        XCTAssertTrue(km().joined)
    }

    func testWitnessDoesNotTakeAuthorsRating() {
        var movie = activity("movie")!.checkIn("Дюна", 0, rating: 5)
        movie.with = [7]
        movie.witnessed = [7]
        let w = movie.asWitness
        XCTAssertEqual(0, w.rating)
        XCTAssertTrue(w.with.isEmpty)
        XCTAssertEqual("Дюна", w.subject)
        let at = Date(timeIntervalSince1970: 1_800_000_000)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let d = cal.dateComponents([.year, .month], from: at)
        let recap = Recap.compute(me: Demo.me, posts: [], prisms: [], period: .month, year: d.year!, month: d.month!,
                                  calendar: cal, witnessed: [WitnessedCheckIn(postId: 1, authorId: 7, checkIn: w, at: at)])
        XCTAssertEqual(1, recap.checkIns)
    }
}

/// Двухфакторный вход: коды TOTP, включение в «Безопасности», вход с кодом
/// (на демо-сервере). Те же проверки, что TwoFactorTest на Android.
final class TwoFactorTests: XCTestCase {
    private let clock = TestClock(Date(timeIntervalSince1970: 1_800_000_000))
    private var now: Int64 { Json.ms(clock.now) }

    override func setUp() {
        super.setUp()
        L10n.shared.setLanguage(.ru)
        L10n.shared.systemLanguage = "ru"
    }

    func testTotpMatchesRfc6238() {
        let key = Array("12345678901234567890".utf8)
        XCTAssertEqual("287082", Totp.code(key: key, step: 59 / 30))
        XCTAssertEqual("081804", Totp.code(key: key, step: 1111111109 / 30))
        XCTAssertEqual("005924", Totp.code(key: key, step: 1234567890 / 30))
        let secret = Totp.newSecret()
        XCTAssertEqual(32, secret.count)
        XCTAssertEqual(20, Totp.base32Decode(secret)?.count)
        XCTAssertEqual(secret, Totp.base32(Totp.base32Decode(Totp.grouped(secret).lowercased())!))
        let step = Totp.check(Totp.code(secret, atMs: now), secret: secret, nowMs: now + 20_000)
        XCTAssertNotNil(step)
        XCTAssertNil(Totp.check(Totp.code(secret, atMs: now), secret: secret, nowMs: now, lastStep: step!))
        XCTAssertNil(Totp.check("12345", secret: secret, nowMs: now))
        XCTAssertNotNil(Totp.recoveryCode().range(of: "^[a-z2-7]{4}-[a-z2-7]{4}$", options: .regularExpression))
    }

    @MainActor func testEnableThenSignInWithCode() async throws {
        let clock = self.clock
        let vm = AppModel(clock: { clock.now }, demoReplies: false)
        let me: () -> User = { [weak vm] in vm?.state.me ?? Demo.me }
        vm.attachNet(Net.demo(clock: { Json.ms(clock.now) }, me: me, tokens: MemoryStore(), login: "demo"))
        await vm.startSessionNow(login: "demo", password: "x", fresh: false)
        XCTAssertTrue(vm.net.session.signedIn)

        await vm.loadTwoFactorNow()
        XCTAssertEqual(false, vm.state.twoFactor?.enabled)
        await vm.startTwoFactorNow("x")
        let secret = try XCTUnwrap(vm.state.twoFactor?.setupSecret)
        XCTAssertTrue(vm.state.twoFactor?.setupUri.hasPrefix("otpauth://totp/Memory:") == true)
        await vm.confirmTwoFactorNow(Totp.code(secret, atMs: now))
        XCTAssertEqual(true, vm.state.twoFactor?.enabled)
        let recovery = try XCTUnwrap(vm.state.twoFactor?.recovery)
        XCTAssertEqual(10, recovery.count)

        // Без кода — карточка просит код, аккаунт заново не заводится
        vm.net.session.clear()
        await vm.startSessionNow(login: "demo", password: "x", fresh: false)
        XCTAssertTrue(vm.state.twoFactorNeeded)
        XCTAssertFalse(vm.net.session.signedIn)

        // Код из приложения (следующее окно — прежний уже использован)
        clock.now = clock.now.addingTimeInterval(30)
        await vm.startSessionNow(login: "demo", password: "x", fresh: false, code: Totp.code(secret, atMs: now))
        XCTAssertFalse(vm.state.twoFactorNeeded)
        XCTAssertTrue(vm.net.session.signedIn)

        // Резервный код — один раз
        vm.net.session.clear()
        await vm.startSessionNow(login: "demo", password: "x", fresh: false, code: recovery[0])
        XCTAssertTrue(vm.net.session.signedIn)
        vm.net.session.clear()
        await vm.startSessionNow(login: "demo", password: "x", fresh: false, code: recovery[0])
        XCTAssertTrue(vm.state.twoFactorNeeded)
    }
}

/// Черновики (на телефоне) и отложенные записи (выходят сами).
/// Те же проверки, что DraftsTest на Android.
final class DraftsTests: XCTestCase {
    override func setUp() {
        super.setUp()
        L10n.shared.setLanguage(.ru)
        L10n.shared.systemLanguage = "ru"
    }

    func testDraftsReplaceKeepLimitAndSurviveSaving() throws {
        let a = PostDraft(id: 1, text: "Первый")
        let b = PostDraft(id: 2, text: "", poll: PollDraft(question: "Куда?", options: ["Горы", "Море"]),
                          place: SharedPlace(lat: 55, lon: 37, title: "Парк"))
        var list = [PostDraft]().saved(a).saved(b)
        XCTAssertEqual([2, 1], list.map(\.id))
        // Тот же черновик — заменяется и поднимается наверх
        var edited = a
        edited.text = "Первый, правка"
        list = list.saved(edited)
        XCTAssertEqual([1, 2], list.map(\.id))
        XCTAssertEqual("Первый, правка", list.first?.text)
        // Пустой не сохраняется; больше предела — старые уходят
        XCTAssertEqual(list, list.saved(PostDraft(id: 3, text: "  ")))
        let many = (1...40).reduce([PostDraft]()) { acc, i in acc.saved(PostDraft(id: Int64(i), text: "№\(i)")) }
        XCTAssertEqual(PostDraft.limit, many.count)
        XCTAssertEqual(40, many.first?.id)
        XCTAssertEqual("📊 Куда?", b.preview)

        // Сохранение на диск: опрос, место и чек-ин на месте
        let vm = AppModel(demoReplies: false)
        let run = activity("run")!.checkIn("Парк", 5)
        vm.saveDraft(b)
        vm.saveDraft(PostDraft(id: 5, text: "С чек-ином", checkIn: run))
        let data = try JSONEncoder().encode(vm.snapshot())
        let back = AppModel(demoReplies: false)
        back.restore(try JSONDecoder().decode(Snapshot.self, from: data))
        XCTAssertEqual([5, 2], back.state.drafts.map(\.id))
        XCTAssertEqual(run, back.state.drafts[0].checkIn)
        XCTAssertEqual(b.poll, back.state.drafts[1].poll)
        XCTAssertEqual(b.place, back.state.drafts[1].place)
        back.deleteDraft(5)
        XCTAssertEqual([2], back.state.drafts.map(\.id))
    }

    func testScheduledPostWaitsAndPublishesNow() {
        let vm = AppModel(demoReplies: false)
        let inHour = Date().addingTimeInterval(60 * 60)
        vm.publish("Завтра расскажу", publishAt: inHour)
        let post = vm.state.posts[0]
        XCTAssertEqual(inHour, post.publishAt)
        // Не в ленте и не на своей странице — в «Запланированных»
        XCTAssertFalse(vm.state.feed.contains { $0.id == post.id })
        XCTAssertFalse(vm.state.postsOf(vm.state.me.id).contains { $0.id == post.id })
        XCTAssertEqual([post.id], vm.state.scheduledPosts.map(\.id))
        // Ушла бы на сервер с publishAt
        XCTAssertEqual(Json.ms(inHour), Json.long(ApiCodec(me: Demo.me).postJson(post), "publishAt"))

        vm.publishNow(post.id)
        XCTAssertTrue(vm.state.feed.contains { $0.id == post.id })
        XCTAssertTrue(vm.state.scheduledPosts.isEmpty)

        // Чек-ин не откладывается; время в прошлом — обычная запись
        vm.publish("", checkIn: activity("run")!.checkIn("Парк", 3), publishAt: inHour)
        XCTAssertNil(vm.state.posts[0].publishAt)
        vm.publish("Сейчас", publishAt: Date().addingTimeInterval(-1))
        XCTAssertNil(vm.state.posts[0].publishAt)
    }
}

/// «Лента с концом», «Продолжение следует», «Капсулы встречи», «Созвездие».
/// Те же проверки, что MomentsTest на Android.
final class MomentsTests: XCTestCase {
    override func setUp() {
        super.setUp()
        L10n.shared.setLanguage(.ru)
        L10n.shared.systemLanguage = "ru"
    }

    private func post(_ id: Int64, _ author: Int, _ at: Double, series: SeriesRef? = nil) -> Post {
        var p = Post(id: id, author: Demo.person(author)!, text: "запись \(id)", minutesAgo: 0)
        p.createdAt = Date(timeIntervalSince1970: at)
        p.series = series
        return p
    }

    func testFeedEndSplitsNewFromSeen() throws {
        let me = Demo.me.id
        let posts = [post(5, 2, 500), post(4, me, 450), post(3, 4, 300), post(2, 2, 200)]
        XCTAssertEqual(posts.map(\.id), FeedEnd.split(posts, mark: nil, meId: me).fresh.map(\.id))
        let parts = FeedEnd.split(posts, mark: Date(timeIntervalSince1970: 300), meId: me)
        XCTAssertEqual([5], parts.fresh.map(\.id))
        XCTAssertEqual([4, 3, 2], parts.seen.map(\.id))
        XCTAssertEqual(Date(timeIntervalSince1970: 500), FeedEnd.seenAt(posts, before: Date(timeIntervalSince1970: 300)))

        let vm = AppModel(demoReplies: false)
        XCTAssertNil(vm.state.feedMark)
        vm.publish("Свежая запись")
        vm.markFeedSeen()
        let seenAt = try XCTUnwrap(vm.state.feedSeenAt)
        XCTAssertNil(vm.state.feedMark)
        let back = AppModel(demoReplies: false)
        back.restore(try JSONDecoder().decode(Snapshot.self, from: JSONEncoder().encode(vm.snapshot())))
        XCTAssertEqual(seenAt.timeIntervalSince1970, try XCTUnwrap(back.state.feedMark).timeIntervalSince1970, accuracy: 0.001)
        XCTAssertFalse(back.state.feedShowSeen)
        back.showSeenFeed()
        XCTAssertTrue(back.state.feedShowSeen)
    }

    func testSeriesPartsAndWaitingForMore() {
        let me = Demo.me.id
        let vm = AppModel(demoReplies: false)
        vm.publish("Как мы строили дом", series: SeriesRef(id: 0, title: "  Дом у озера ", part: 1))
        let first = vm.state.posts[0]
        XCTAssertEqual(SeriesRef(id: first.id, title: "Дом у озера", part: 1), first.series)
        vm.publish("Фундамент", series: vm.state.mySeries[0])
        XCTAssertEqual(SeriesRef(id: first.id, title: "Дом у озера", part: 2), vm.state.posts[0].series)
        XCTAssertEqual([1, 2], Series.parts(vm.state.posts, id: first.id).compactMap { $0.series?.part })
        XCTAssertNil(Series.start(1, title: "   "))

        let theirs = [post(10, 2, 100, series: SeriesRef(id: 10, title: "Ночное небо", part: 1))]
        XCTAssertTrue(Series.fresh(theirs, meId: me, known: [10: 1]).posts.isEmpty)
        let withNext = theirs + [post(11, 2, 200, series: SeriesRef(id: 10, title: "Ночное небо", part: 2))]
        let r = Series.fresh(withNext, meId: me, known: [10: 1])
        XCTAssertEqual([11], r.posts.map(\.id))
        XCTAssertEqual(2, r.known[10])
        XCTAssertTrue(Series.fresh(withNext, meId: me, known: r.known).posts.isEmpty)
        XCTAssertTrue(Series.fresh(withNext, meId: me, known: [:]).posts.isEmpty)

        let codec = ApiCodec(me: Demo.me)
        let json = codec.postJson(vm.state.posts[0])
        XCTAssertEqual(2, codec.postOf(json)?.series?.part)
    }

    @MainActor func testCapsuleOpensWhenWeMeet() async throws {
        let vm = AppModel(demoReplies: false)
        let me = vm.state.me.id
        let vera = try XCTUnwrap(Demo.person(2))
        XCTAssertEqual("Напишите, что положить в капсулу", vm.sealCapsule(vera.id, text: "  "))
        XCTAssertNil(vm.sealCapsule(vera.id, text: "Спасибо, что тогда приехала"))
        XCTAssertTrue(vm.state.capsules[0].sealed)

        // Встреча: Вера отметила меня в чек-ине (демо-сервер), я подтвердил — открылась
        try await vm.syncWitness()
        let ask = try XCTUnwrap(vm.state.witnessRequests.first)
        XCTAssertEqual(vera.id, ask.author.id)
        vm.witness(ask.id, confirm: true)
        XCTAssertFalse(vm.state.capsules[0].sealed)
        XCTAssertTrue(vm.state.activity.contains { $0.kind == .capsuleOpened && $0.actorId == vera.id })

        let now = Date()
        let list = [MeetingCapsule(id: 1, fromId: me, toId: vera.id, createdAt: now),
                    MeetingCapsule(id: 2, fromId: 4, toId: me, createdAt: now),
                    MeetingCapsule(id: 3, fromId: me, toId: 4, createdAt: now, openedAt: now)]
        let opened = Capsules.open(list, meId: me, friendId: 4, now: now)
        XCTAssertEqual(1, opened.opened)
        XCTAssertEqual([true, false, false], opened.list.map(\.sealed))
        let full = (1...Capsules.maxSealed).map { MeetingCapsule(id: Int64($0), fromId: me, toId: vera.id, createdAt: now) }
        XCTAssertFalse(Capsules.canSeal(full, meId: me, friendId: vera.id))
        XCTAssertTrue(Capsules.canSeal(full, meId: me, friendId: 4))

        let back = try JSONDecoder().decode(Snapshot.self, from: JSONEncoder().encode(vm.snapshot()))
        XCTAssertEqual(vm.state.capsules.count, back.capsules?.count)
    }

    func testConstellationBrightensWithSharedMoments() throws {
        let me = Demo.me.id
        let vera = try XCTUnwrap(Demo.person(2))
        let alina = try XCTUnwrap(Demo.person(4))
        var run = activity("run")!.checkIn("Парк", 5)
        run.with = [vera.id]
        run.witnessed = [vera.id]
        var p = Post(id: 1, author: Demo.me, text: "", minutesAgo: 0)
        p.createdAt = Date(timeIntervalSince1970: 50)
        p.checkIn = run
        let stars = Constellation.build(meId: me, friends: [vera, alina], posts: [p], chats: [], witnessed: [], capsules: [])
        XCTAssertEqual([vera.id, alina.id], stars.map(\.id))
        XCTAssertEqual(1, stars[0].together)
        XCTAssertGreaterThan(stars[0].brightness, stars[1].brightness)
        XCTAssertLessThan(stars[0].x * stars[0].x + stars[0].y * stars[0].y, stars[1].x * stars[1].x + stars[1].y * stars[1].y)
        XCTAssertTrue(Constellation.build(meId: me, friends: [], posts: [p], chats: [], witnessed: [], capsules: []).isEmpty)
    }
}

/// Правка после публикации: порядок карусели, обложка, подписи к фото.
/// Те же проверки, что PostEditTest на Android.
final class PostEditTests: XCTestCase {
    override func setUp() {
        super.setUp()
        L10n.shared.setLanguage(.ru)
        L10n.shared.systemLanguage = "ru"
    }

    private func photo(_ id: String) -> Attachment { Attachment(id: id, kind: .photo, fileName: "\(id).jpg") }

    func testReorderCoverAndCaptions() {
        let list = [photo("a"), photo("b"), photo("c")]
        XCTAssertEqual(["b", "a", "c"], PostEdit.move(list, id: "a", by: 1).map(\.id))
        XCTAssertEqual(list, PostEdit.move(list, id: "a", by: -1))
        XCTAssertEqual(list, PostEdit.move(list, id: "c", by: 1))
        XCTAssertEqual(["c", "a", "b"], PostEdit.cover(list, id: "c").map(\.id))
        XCTAssertEqual(PostEdit.maxCaption, PostEdit.caption(list, id: "b", text: String(repeating: "x", count: 500))[1].caption.count)
        var c = photo("c")
        c.caption = "  Вершина  "
        let kept = PostEdit.kept(list, [c, photo("zzz"), photo("a")])
        XCTAssertEqual(["c", "a"], kept.map(\.id))
        XCTAssertEqual("Вершина", kept[0].caption)
    }

    func testEditSavesOrderAndCaptions() {
        let vm = AppModel(demoReplies: false)
        vm.publish("Поход", media: [photo("a"), photo("b"), photo("c")])
        let post = vm.state.posts[0]
        let edited = PostEdit.caption(PostEdit.cover(post.media, id: "c"), id: "a", text: "Утро у озера")
        XCTAssertNil(vm.saveEdit(post.id, post.text, edited))
        let after = vm.state.posts.first { $0.id == post.id }!
        XCTAssertEqual(["c", "a", "b"], after.media.map(\.id))
        XCTAssertEqual("Утро у озера", after.media[1].caption)
        XCTAssertNotNil(after.editedAt)
        let codec = ApiCodec(me: Demo.me)
        XCTAssertEqual("Утро у озера", codec.postOf(codec.postJson(after))?.media[1].caption)
    }
}

/// Выбор ленты: «Друзья», «Для вас», свои ленты и «Почему я это вижу».
/// Те же проверки, что FeedModesTest на Android.
final class FeedModesTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 10_000_000)

    override func setUp() {
        super.setUp()
        L10n.shared.setLanguage(.ru)
        L10n.shared.systemLanguage = "ru"
    }

    private func post(_ id: Int64, _ author: Int, hoursAgo: Double, text: String = "запись", likes: Int = 0, comments: Int = 0) -> Post {
        var p = Post(id: id, author: Demo.person(author)!, text: text, minutesAgo: 0)
        p.createdAt = now.addingTimeInterval(-hoursAgo * 3600)
        p.likes = likes
        p.comments = comments
        return p
    }

    func testChoiceKeys() {
        XCTAssertEqual(.forYou, FeedChoice.of("foryou"))
        XCTAssertEqual(.custom(7), FeedChoice.of("custom:7"))
        XCTAssertEqual(.friends, FeedChoice.of("custom:x"))
    }

    func testForYouRanksCloseAndDiscussedHigher() {
        let quiet = post(1, 4, hoursAgo: 1)
        let discussed = post(2, 4, hoursAgo: 3, likes: 40, comments: 12)
        let close = post(3, 2, hoursAgo: 2)
        let stale = post(4, 2, hoursAgo: 24 * 7)
        let ranked = FeedRank.forYou([quiet, discussed, close, stale], explore: [], following: [2, 4], closeness: [2: 1], now: now).map(\.id)
        XCTAssertEqual(4, ranked.last)
        XCTAssertLessThan(ranked.firstIndex(of: 2)!, ranked.firstIndex(of: 1)!)
        XCTAssertLessThan(ranked.firstIndex(of: 3)!, ranked.firstIndex(of: 1)!)
        let mixed = FeedRank.forYou([quiet], explore: [post(5, 5, hoursAgo: 1)], following: [4], closeness: [:], now: now)
        XCTAssertEqual([1, 5], mixed.map(\.id))
    }

    func testCustomFeedRulesAndWhy() {
        XCTAssertEqual(["горы", "море", "кофе"], FeedRank.parseTags("#Горы, море  #кофе"))
        let hike = post(1, 2, hoursAgo: 1, text: "Утро на вершине #горы")
        let sea = post(2, 4, hoursAgo: 1, text: "#море")
        XCTAssertTrue(CustomFeed(id: 1, name: "Горы", tags: ["горы"]).matches(hike))
        XCTAssertFalse(CustomFeed(id: 1, name: "Горы", tags: ["горы"]).matches(sea))
        XCTAssertFalse(FeedRank.hasTag(post(3, 2, hoursAgo: 1, text: "#горыч"), "горы"))
        let vera = CustomFeed(id: 2, name: "Вера", people: [2], kinds: [.text])
        XCTAssertEqual([1], FeedRank.custom([hike, sea], explore: [], vera).map(\.id))
        let why = FeedRank.why(hike, choice: .custom(2), meId: Demo.me.id, following: [2], closeness: [:], custom: vera, feedMark: nil, now: now)
        XCTAssertEqual("Подходит под ленту «Вера»", why.first)
        XCTAssertTrue(why.contains("Тип записи: Только текст"))

        let p = post(4, 2, hoursAgo: 2, likes: 9, comments: 4)
        let forYou = FeedRank.why(p, choice: .forYou, meId: Demo.me.id, following: [2], closeness: [2: 0.9], custom: nil, feedMark: nil, now: now)
        XCTAssertTrue(forYou.contains("Многим понравилось: 9"))
        XCTAssertTrue(forYou.contains("Свежая запись"))
        XCTAssertEqual(["Популярно у других людей на сервере"],
                       FeedRank.why(post(5, 5, hoursAgo: 30), choice: .forYou, meId: Demo.me.id, following: [2], closeness: [:], custom: nil, feedMark: nil, now: now))
    }

    func testCustomFeedsAreSavedAndChosen() throws {
        let vm = AppModel(demoReplies: false)
        XCTAssertEqual("Назовите ленту", vm.saveCustomFeed(CustomFeed(id: 0, name: "  ", tags: ["горы"])))
        XCTAssertNil(vm.saveCustomFeed(CustomFeed(id: 0, name: "Горы", people: [2], tags: ["горы"])))
        let f = try XCTUnwrap(vm.state.customFeeds.first)
        XCTAssertEqual(FeedChoice.custom(f.id).key, vm.state.feedChoice)
        let back = try JSONDecoder().decode(Snapshot.self, from: JSONEncoder().encode(vm.snapshot()))
        XCTAssertEqual(vm.state.customFeeds, back.customFeeds)
        vm.deleteCustomFeed(f.id)
        XCTAssertEqual(FeedChoice.friends.key, vm.state.feedChoice)
    }
}

/// «Мгновения»: мысль на сутки над чатами, ответ — в личку. Те же проверки, что MomentNotesTest.
final class MomentNotesTests: XCTestCase {
    override func setUp() {
        super.setUp()
        L10n.shared.setLanguage(.ru)
        L10n.shared.systemLanguage = "ru"
    }

    func testActiveKeepsFreshOnePerPerson() {
        let now = Date()
        let list = [
            Moment(userId: 2, text: "старое", createdAt: now.addingTimeInterval(-Moments.ttl - 1)),
            Moment(userId: 4, text: "первое", createdAt: now.addingTimeInterval(-5)),
            Moment(userId: 4, text: "новое", createdAt: now.addingTimeInterval(-1)),
            Moment(userId: 6, text: "", emoji: "☕", createdAt: now.addingTimeInterval(-2)),
        ]
        XCTAssertEqual(["новое", ""], Moments.active(list, now: now).map(\.text))
        XCTAssertEqual("↩ «☕»\nи мне налей", Moments.reply(list[3], "  и мне налей "))
    }

    func testSetReplyAndSave() throws {
        let vm = AppModel(demoReplies: false)
        XCTAssertFalse(vm.state.momentsShown.isEmpty)
        XCTAssertEqual("Напишите пару слов", vm.setMoment("  "))
        XCTAssertNil(vm.setMoment(" Еду к морю ", emoji: "🌊"))
        XCTAssertEqual("🌊 Еду к морю", Moments.title(try XCTUnwrap(vm.state.myMomentShown)))
        let back = try JSONDecoder().decode(Snapshot.self, from: JSONEncoder().encode(vm.snapshot()))
        XCTAssertEqual(vm.state.myMoment?.text, back.myMoment?.text)
        let m = vm.state.momentsShown[0]
        XCTAssertNil(vm.replyToMoment(m, "Круто!"))
        let chat = try XCTUnwrap(vm.state.chats.first { $0.peer.id == m.userId })
        XCTAssertTrue(chat.messages.last?.text.hasPrefix("↩ «\(Moments.title(m))»") ?? false)
        vm.clearMoment()
        XCTAssertNil(vm.state.myMomentShown)
    }
}

/// Живой чат группы. Те же проверки, что LiveRoomTest на Android.
final class LiveRoomTests: XCTestCase {
    override func setUp() {
        super.setUp()
        L10n.shared.setLanguage(.ru)
        L10n.shared.systemLanguage = "ru"
    }

    func testMergeKeepsOrderAndReplacesPending() {
        let room = LiveRoom(communityId: 7, messages: [
            RoomMessage(id: 10, communityId: 7, authorId: 2, text: "привет", sentAt: 100),
            RoomMessage(id: -1, communityId: 7, authorId: 1, text: "и тебе", sentAt: 200, pending: true),
        ])
        let merged = LiveChat.merge(room, [
            RoomMessage(id: 12, communityId: 7, authorId: 1, text: "и тебе", sentAt: 210),
            RoomMessage(id: 11, communityId: 7, authorId: 3, text: "всем", sentAt: 205),
        ], meId: 1)
        XCTAssertEqual([10, 11, 12], merged.messages.map(\.id))
        XCTAssertEqual(12, LiveChat.lastId(merged))
    }

    func testOnlyMembersTalkAndEventsArrive() throws {
        let vm = AppModel(demoReplies: false)
        let joined = try XCTUnwrap(vm.state.groups.first { $0.joined })
        vm.openRoom(joined.id)
        XCTAssertEqual(joined.id, vm.state.liveRoom?.communityId)
        XCTAssertNil(vm.sayInRoom("Пробежка в 8?"))
        XCTAssertEqual("Пробежка в 8?", vm.state.liveRoom?.messages.last?.text)
        vm.onRealtime(.communityChat(communityId: joined.id, message: ["id": 500, "community": joined.id, "author": 2, "text": "Я за!", "sentAt": 1000], deleted: 0))
        XCTAssertTrue(vm.state.liveRoom?.messages.contains { $0.text == "Я за!" } ?? false)
        vm.onRealtime(.communityChat(communityId: joined.id, message: nil, deleted: 500))
        XCTAssertFalse(vm.state.liveRoom?.messages.contains { $0.id == 500 } ?? true)
        vm.closeRoom()
        XCTAssertNil(vm.state.liveRoom)
        if let g = vm.state.groups.first(where: { !$0.joined }) {
            vm.openRoom(g.id)
            XCTAssertNil(vm.state.liveRoom)
        }
    }
}

/// Статистика автора. Те же проверки, что AuthorStatsTest на Android.
final class AuthorStatsTests: XCTestCase {
    override func setUp() {
        super.setUp()
        L10n.shared.setLanguage(.ru)
        L10n.shared.systemLanguage = "ru"
    }

    func testHoursShiftToLocalTime() {
        let utc = (0..<24).map { $0 == 9 ? 5 : ($0 == 23 ? 2 : 0) }
        // Москва: UTC+3 — 9:00 UTC это 12:00, 23:00 UTC — 2:00 ночи
        let local = AuthorStatsMath.shiftHours(utc, offsetHours: 3)
        XCTAssertEqual(local[12], 5)
        XCTAssertEqual(local[2], 2)
        XCTAssertEqual(AuthorStatsMath.bestHours(local), [2, 12])
        XCTAssertEqual(AuthorStatsMath.bestHours(Array(repeating: 0, count: 24)), [])
        XCTAssertEqual(AuthorStatsMath.shiftHours(utc, offsetHours: -5)[4], 5)
    }

    func testParsesServerAnswer() {
        let o: JSONObject = [
            "days": 7, "posts": 2, "views": 30, "likes": 4, "comments": 2, "followers": 10, "newFollowers": 3,
            "byDay": Array(0..<7), "byHour": (0..<24).map { $0 == 0 ? 7 : 0 },
            "top": [["id": 5, "text": "Привет", "views": 20, "likes": 3, "comments": 1]],
        ]
        let st = AuthorStatsMath.parse(o, offsetHours: 3)
        XCTAssertEqual(st.views, 30)
        XCTAssertEqual(st.newFollowers, 3)
        XCTAssertEqual(st.byHour[3], 7)
        XCTAssertEqual(st.engagement, 20)
        XCTAssertEqual(st.top.map(\.id), [5])
        XCTAssertFalse(st.estimated)
    }

    @MainActor func testDemoEstimatesFromOwnPosts() throws {
        let vm = AppModel(demoReplies: false)
        vm.publish("Моя запись для статистики")
        vm.openProfileSection(.stats)
        let st = try XCTUnwrap(vm.state.authorStats)
        XCTAssertTrue(st.estimated)
        XCTAssertEqual(st.days, 7)
        XCTAssertEqual(st.byDay.count, 7)
        XCTAssertEqual(st.byHour.count, 24)
        XCTAssertGreaterThanOrEqual(st.posts, 1)
        XCTAssertEqual(st.byDay.reduce(0, +), st.views)
        XCTAssertEqual(st.byHour.reduce(0, +), st.views)
        XCTAssertTrue(st.top.contains { $0.text == "Моя запись для статистики" })
        vm.loadStats(30)
        XCTAssertEqual(vm.state.authorStats?.byDay.count, 30)
    }
}

/// «Заметки читателей». Те же проверки, что ReaderNotesTest на Android.
final class ReaderNotesTests: XCTestCase {
    override func setUp() {
        super.setUp()
        L10n.shared.setLanguage(.ru)
        L10n.shared.systemLanguage = "ru"
    }

    private func note(_ helpful: Int, _ unhelpful: Int, rating: Bool? = nil, id: Int64 = 1) -> NoteItem {
        NoteItem(id: id, text: "Контекст к записи", source: "", createdAt: nil, helpful: helpful, unhelpful: unhelpful,
                 shown: helpful >= 3 && helpful >= 2 * unhelpful, mine: false, canRate: true, rating: rating)
    }

    func testChecksTextAndSource() {
        XCTAssertNotNil(ReaderNotes.problem("Коротко", source: ""))
        XCTAssertNotNil(ReaderNotes.problem(String(repeating: "x", count: 501), source: ""))
        XCTAssertNotNil(ReaderNotes.problem("Достаточно длинная заметка", source: "javascript:alert(1)"))
        XCTAssertNil(ReaderNotes.problem("Достаточно длинная заметка", source: ""))
        XCTAssertNil(ReaderNotes.problem("Достаточно длинная заметка", source: "https://example.org/a?b=1"))
        XCTAssertEqual(ReaderNotes.host("https://www.example.org/path?q=1"), "example.org")
    }

    func testRatingRightAwayAndShownRule() {
        let third = ReaderNotes.rated(note(2, 0), true)
        XCTAssertEqual(third.helpful, 3)
        XCTAssertTrue(third.shown)
        let flipped = ReaderNotes.rated(third, false)
        XCTAssertEqual(flipped.helpful, 2)
        XCTAssertEqual(flipped.unhelpful, 1)
        XCTAssertFalse(flipped.shown)
        let cleared = ReaderNotes.rated(flipped, nil)
        XCTAssertEqual(cleared.unhelpful, 0)
        XCTAssertNil(cleared.rating)
        XCTAssertFalse(ReaderNotes.rated(note(4, 2), false).shown)
        XCTAssertEqual(ReaderNotes.sorted([note(1, 0, id: 1), note(5, 0, id: 2), note(2, 0, id: 3)]).map(\.id), [2, 3, 1])
    }

    func testParsesServerNoteAndKeepsItWithPost() throws {
        let n = ReaderNotes.parse(["id": 7, "text": "Высота уточнена в 2020", "source": "https://example.org",
                                   "helpful": 3, "unhelpful": 1, "shown": true, "mine": false, "canRate": true, "rating": "helpful"])
        XCTAssertEqual(n.rating, true)
        XCTAssertTrue(n.shown)
        XCTAssertEqual(ReaderNotes.parse(["rating": "unhelpful"]).rating, false)
        XCTAssertNil(ReaderNotes.parse(["rating": NSNull()]).rating)

        // С сервера — в запись
        let codec = ApiCodec(me: Demo.me)
        var o = codec.postJson(Demo.posts[0])
        o["note"] = ["id": 7, "text": "Высота уточнена в 2020", "source": "https://example.org"]
        XCTAssertEqual(codec.postOf(o)?.note, ReaderNote(id: 7, text: "Высота уточнена в 2020", source: "https://example.org"))
        // И сохраняется на телефоне вместе с записью
        var post = Demo.posts[0]
        post.note = ReaderNote(id: 7, text: "Высота уточнена в 2020", source: "https://example.org")
        let back = try JSONDecoder().decode(Post.self, from: JSONEncoder().encode(post))
        XCTAssertEqual(back.note, post.note)
    }

    func testServerErrorsInWords() {
        XCTAssertEqual(ReaderNotes.errorText(NetError(.client, code: 429, message: "{\"error\":\"Не больше 5 заметок в сутки\"}")), "Не больше 5 заметок в сутки")
        XCTAssertEqual(ReaderNotes.errorText(NetError(.offline)), "Нет связи")
    }

    @MainActor func testDemoHasNoNotes() throws {
        let vm = AppModel(demoReplies: false)
        let post = try XCTUnwrap(vm.state.posts.first)
        XCTAssertFalse(vm.canNote(post))
        vm.openNotes(post.id)
        let sheet = try XCTUnwrap(vm.state.notesSheet)
        XCTAssertFalse(sheet.loading)
        XCTAssertNotNil(sheet.error)
        vm.closeNotes()
        XCTAssertNil(vm.state.notesSheet)
    }
}

/// Расшифровка голосовых и видео. Те же проверки, что TranscriptsTest на Android.
final class TranscriptsTests: XCTestCase {
    private final class FakeSpeech: SpeechEngine {
        let text: String
        var calls = 0
        init(_ text: String) { self.text = text }
        var available: Bool { true }
        func transcribe(_ url: URL, language: String, onProgress: @escaping (Double) -> Void) async throws -> String {
            calls += 1
            onProgress(0.5)
            return text
        }
    }

    private let voice = Attachment(id: "v1", kind: .document, fileName: "voice.m4a", voiceFlag: true, durationMs: 5_000)

    override func setUp() {
        super.setUp()
        L10n.shared.setLanguage(.ru)
        L10n.shared.systemLanguage = "ru"
    }

    func testJoinsSegmentsIntoText() {
        XCTAssertEqual(Transcripts.join([" привет  как дела", "", "завтра в   семь "]), "Привет как дела Завтра в семь")
        XCTAssertEqual(Transcripts.join([" ", ""]), "")
        XCTAssertEqual(Transcripts.shown(""), "Речи не слышно")
    }

    func testVoiceAndVideoOnly() {
        XCTAssertTrue(Transcripts.eligible(voice))
        XCTAssertTrue(Transcripts.eligible(Attachment(id: "x", kind: .video, fileName: "a.mp4")))
        XCTAssertFalse(Transcripts.eligible(Attachment(id: "x", kind: .photo, fileName: "a.jpg")))
        XCTAssertFalse(Transcripts.eligible(Attachment(id: "x", kind: .document, fileName: "a.pdf")))
        var long = voice
        long.durationMs = 11 * 60_000
        XCTAssertTrue(Transcripts.tooLong(long))
        XCTAssertEqual(Transcripts.key(Attachment(id: "", kind: .video, fileName: "a.mp4")), "a.mp4")
    }

    @MainActor func testSaysWhyItCannot() {
        let vm = AppModel(demoReplies: false)
        vm.transcribe(voice)
        guard case .failed = vm.transcriptOf(voice) else { return XCTFail("нет распознавания — должна быть причина") }
        let fake = FakeSpeech("не должно звать")
        vm.attachSpeech(fake)
        XCTAssertTrue(vm.canTranscribe)
        let long = Attachment(id: "v2", kind: .document, fileName: "long.m4a", voiceFlag: true, durationMs: 20 * 60_000)
        vm.transcribe(long)
        guard case .failed(let reason) = vm.transcriptOf(long) else { return XCTFail() }
        XCTAssertTrue(reason.contains("10 минут"))
        let remote = Attachment(id: "v3", kind: .document, fileName: "/v1/uploads/abc", voiceFlag: true)
        vm.transcribe(remote)
        guard case .failed = vm.transcriptOf(remote) else { return XCTFail() }
        XCTAssertEqual(fake.calls, 0)
    }

    @MainActor func testTextIsReadyAndKept() async throws {
        let vm = AppModel(demoReplies: false)
        vm.attachSpeech(FakeSpeech("Буду через пять минут"))
        vm.transcribe(voice)
        for _ in 0..<100 {
            if case .done = vm.transcriptOf(voice) { break }
            try await Task.sleep(nanoseconds: 20_000_000)
        }
        XCTAssertEqual(vm.transcriptOf(voice), .done("Буду через пять минут"))
        // Хранится на телефоне вместе с остальным
        let data = try JSONEncoder().encode(vm.snapshot())
        let back = AppModel(demoReplies: false)
        back.restore(try JSONDecoder().decode(Snapshot.self, from: data))
        XCTAssertEqual(back.transcriptOf(voice), .done("Буду через пять минут"))
    }
}
