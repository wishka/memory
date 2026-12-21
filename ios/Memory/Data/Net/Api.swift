import Foundation

/// Клиент API Memory (контракт — docs/openapi.yaml). Знает пути и формат,
/// но не то, как запрос летит: это Transport (URLSession или демо-сервер).
///
/// Записи и сообщения в JSON — тем же форматом, что у Android
/// (StateStore.Codec: автор — номером, время — мс, вложение — path): один
/// формат для обеих платформ. См. ApiCodec ниже.
///
/// Все изменения несут Idempotency-Key: если ответ потерялся и очередь
/// повторит запрос, сервер вернёт тот же результат, а не создаст дубль.
final class Api {
    static let page = 20
    static let json = "application/json; charset=utf-8"

    private let transport: Transport
    private let me: () -> User
    /// Вход на сервер (токены); nil — без входа (тесты сети без авторизации).
    let session: Session?

    init(transport: Transport, me: @escaping () -> User, session: Session? = nil) {
        self.transport = transport
        self.me = me
        self.session = session
    }

    private func codec() -> ApiCodec { ApiCodec(me: me()) }

    /// Запрос с токеном; не 2xx — NetError, нет сети — NetError(.offline).
    /// 401 — обновить токен и повторить один раз; не обновился — сессия
    /// стёрта, наружу NetError(.auth).
    func call(_ request: HttpRequest) async throws -> HttpResponse {
        let first = try await raw(request)
        if first.code != 401 || request.path.hasPrefix("/v1/auth/") { return try checked(first) }
        guard let s = session, s.refresh != nil else { return try checked(first) }
        let renewed = try await refreshTokens()
        if !renewed { return try checked(first) }
        let second = try await raw(request)
        return try checked(second)
    }

    private func raw(_ request: HttpRequest) async throws -> HttpResponse {
        var req = request
        if let tok = session?.access { req.headers["Authorization"] = "Bearer \(tok)" }
        if req.header("Accept") == nil { req.headers["Accept"] = "application/json" }
        do {
            return try await transport.send(req)
        } catch {
            if error is CancellationError { throw error }
            throw NetError.of(error)
        }
    }

    private func checked(_ r: HttpResponse) throws -> HttpResponse {
        if !r.ok { throw NetError.of(r) }
        return r
    }

    /// Обновление токенов, которое уже идёт: параллельные 401 ждут его, а не
    /// шлют свой запрос. Токен обновления одноразовый — второй запрос с тем же
    /// токеном получил бы 401, и сессия стёрлась бы (человека выкинуло бы из аккаунта).
    private let refreshGate = NSLock()
    private var refreshing: Task<Bool, Error>?

    /// Новая пара токенов по токену обновления. false — не вышло (вышли с этого устройства).
    @discardableResult
    func refreshTokens() async throws -> Bool {
        let task = joinRefresh()
        defer { finishRefresh(task) }
        return try await task.value
    }

    private func joinRefresh() -> Task<Bool, Error> {
        refreshGate.lock()
        defer { refreshGate.unlock() }
        if let running = refreshing { return running }
        let task = Task { try await self.renewTokens() }
        refreshing = task
        return task
    }

    private func finishRefresh(_ task: Task<Bool, Error>) {
        refreshGate.lock()
        if refreshing == task { refreshing = nil }
        refreshGate.unlock()
    }

    private func renewTokens() async throws -> Bool {
        guard let s = session, let token = s.refresh else { return false }
        let body: JSONObject = ["refresh": token]
        let request = HttpRequest(method: "POST", path: "/v1/auth/refresh", body: Json.data(body), contentType: Self.json)
        let r = try await raw(request)
        if r.code == 401 || r.code == 403 {
            s.clear()
            return false
        }
        _ = try checked(r)
        s.save(try parse(r))
        return true
    }

    // MARK: - Двухфакторный вход (docs/API.md)

    /// Включён ли и сколько осталось резервных кодов.
    func twoFactorStatus() async throws -> (enabled: Bool, recoveryLeft: Int) {
        let o = try await getJson("/v1/me/2fa")
        return (Json.bool(o, "enabled"), Json.int(o, "recoveryLeft"))
    }

    /// Шаг 1: по паролю — секрет (base32) и ссылка otpauth:// для приложения-аутентификатора.
    func twoFactorSetup(password: String) async throws -> (secret: String, uri: String) {
        let o = try await sendJson("POST", "/v1/me/2fa/setup", ["password": password], key: nil)
        return (Json.string(o, "secret"), Json.string(o, "uri"))
    }

    /// Шаг 2: код из приложения — включено; ответ — резервные коды (показать один раз).
    func twoFactorEnable(code: String) async throws -> [String] {
        let o = try await sendJson("POST", "/v1/me/2fa/enable", ["code": code.trimmingCharacters(in: .whitespaces)], key: nil)
        return Json.strings(o, "recovery")
    }

    func twoFactorDisable(password: String, code: String) async throws {
        _ = try await sendJson("POST", "/v1/me/2fa/disable", ["password": password, "code": code.trimmingCharacters(in: .whitespaces)], key: nil)
    }

    func twoFactorRecovery(password: String, code: String) async throws -> [String] {
        let o = try await sendJson("POST", "/v1/me/2fa/recovery", ["password": password, "code": code.trimmingCharacters(in: .whitespaces)], key: nil)
        return Json.strings(o, "recovery")
    }

    // MARK: - Вход и устройства

    /// Войти: логин, пароль, это устройство («iPhone», «ios»). code — двухфакторный
    /// вход: 6 цифр из приложения-аутентификатора или резервный код; нужен — NetError.secondFactor.
    func signIn(login: String, password: String, device: String, platform: String, code: String? = nil) async throws {
        let deviceJson: JSONObject = ["name": device, "platform": platform]
        var body: JSONObject = [:]
        body["login"] = login
        body["password"] = password
        body["device"] = deviceJson
        if let code, !code.trimmingCharacters(in: .whitespaces).isEmpty { body["code"] = code.trimmingCharacters(in: .whitespaces) }
        let request = HttpRequest(method: "POST", path: "/v1/auth/login", body: Json.data(body), contentType: Self.json)
        let r = try await call(request)
        let tokens = try parse(r)
        session?.save(tokens)
    }

    /// Новый аккаунт на сервере (настоящем; демо-серверу не нужен — он
    /// пускает любого). 409 — логин занят: NetError(.conflict).
    func register(login: String, password: String, name: String, device: String, platform: String) async throws {
        let deviceJson: JSONObject = ["name": device, "platform": platform]
        var body: JSONObject = [:]
        body["login"] = login
        body["password"] = password
        body["name"] = name
        body["device"] = deviceJson
        let request = HttpRequest(method: "POST", path: "/v1/auth/register", body: Json.data(body), contentType: Self.json)
        let r = try await call(request)
        let tokens = try parse(r)
        session?.save(tokens)
    }

    /// Выйти с этого устройства: токены на сервере отзываются.
    func signOut() async {
        _ = try? await call(HttpRequest(method: "POST", path: "/v1/auth/logout"))
        session?.clear()
    }

    func devices() async throws -> [DeviceInfo] {
        let o = try await getJson("/v1/devices")
        return Json.objects(o, "items").map { d in
            DeviceInfo(
                id: Json.string(d, "id"), name: Json.string(d, "name"), platform: Json.string(d, "platform"),
                lastSeen: Json.long(d, "lastSeen"), current: Json.bool(d, "current")
            )
        }
    }

    func revokeDevice(_ id: String) async throws {
        _ = try await call(HttpRequest(method: "DELETE", path: "/v1/devices/\(id)"))
    }

    func revokeOtherDevices() async throws {
        _ = try await call(HttpRequest(method: "POST", path: "/v1/devices/revoke-others"))
    }

    /// Профиль с сервера; nil — на сервере его ещё нет (первый вход).
    func profile() async throws -> ProfileSync? {
        do {
            let o = try await getJson("/v1/me")
            return ProfileSync(json: o, updatedAt: Json.long(o, "updatedAt"))
        } catch let e as NetError where e.code == 404 {
            return nil
        }
    }

    // MARK: - Люди

    /// Поиск людей на сервере (от 2 знаков): они же попадают в справочник.
    func searchUsers(_ query: String) async throws -> [User] {
        let o = try await getJson("/v1/users", ["q": query])
        return Json.objects(o, "items").compactMap { Directory.remember($0) }
    }

    /// Человек по номеру (имя, ключ шифрования).
    @discardableResult
    func user(_ id: Int) async throws -> User? {
        let o = try await getJson("/v1/users/\(id)")
        return Directory.remember(o)
    }

    /// Личная переписка с человеком: номер выбирает сервер, у пары она одна.
    func directChat(_ userId: Int) async throws -> Int {
        let body: JSONObject = ["user": userId]
        let o = try await sendJson("POST", "/v1/chats/direct", body, key: nil)
        guard o["id"] != nil else { throw NetError(.badData, message: "Нет номера переписки") }
        return Json.int(o, "id")
    }

    /// Свой открытый ключ — чтобы собеседники могли писать в секретную переписку.
    func putKey(_ publicKey: [UInt8]) async throws {
        let body: JSONObject = ["publicKey": Data(publicKey).base64EncodedString()]
        _ = try await sendJson("PUT", "/v1/me/key", body, key: nil)
    }

    /// Подписаться: ответ — "following" (открытый профиль) или "requested" (заявка).
    func follow(_ userId: Int) async throws -> String {
        let o = try await sendJson("PUT", "/v1/users/\(userId)/follow", [:], key: nil)
        return Json.string(o, "state")
    }

    private func people(_ path: String) async throws -> [User] {
        let o = try await getJson(path)
        return Json.objects(o, "items").compactMap { Directory.remember($0) }
    }

    /// На кого я подписан.
    func following() async throws -> [User] { try await people("/v1/me/following") }

    /// Мои заявки, которые ещё ждут ответа.
    func sentRequests() async throws -> [User] { try await people("/v1/me/sent") }

    /// Заявки ко мне.
    func followRequests() async throws -> [User] { try await people("/v1/me/requests") }

    /// «Интересное»: записи людей, на которых я не подписан.
    func explore(_ cursor: String?, limit: Int = Api.page) async throws -> Page<Post> {
        let o = try await getJson("/v1/explore", query(cursor, limit))
        return posts(o)
    }

    // MARK: - Комментарии и истории

    /// Комментарии к записи по порядку (до 100 — больше под одной записью не показываем).
    func comments(_ postId: Int64) async throws -> [Comment] {
        let o = try await getJson("/v1/posts/\(postId)/comments", ["limit": "100"])
        let c = codec()
        return Json.objects(o, "items").compactMap { c.commentOf($0) }
    }

    /// Комментарий: ответ — он же с номером сервера.
    func addComment(_ postId: Int64, _ comment: Comment, key: String) async throws -> Comment {
        let c = codec()
        let o = try await sendJson("POST", "/v1/posts/\(postId)/comments", commentBody(comment), key: key)
        guard let saved = c.commentOf(o) else { throw NetError(.badData, message: "Не комментарий") }
        return saved
    }

    /// Тело нового комментария: текст, ответ кому, стикер, фото/видео/гифки.
    func commentBody(_ comment: Comment) -> JSONObject {
        let c = codec()
        var body: JSONObject = [:]
        body["text"] = comment.text
        body["replyTo"] = comment.replyTo ?? ""
        if let sticker = comment.sticker { body["sticker"] = c.attachmentJson(sticker) }
        if !comment.media.isEmpty { body["media"] = comment.media.map { c.attachmentJson($0) } }
        return body
    }

    /// Живые истории тех, на кого подписан, и свои; seen — смотрел ли я её.
    func stories() async throws -> [(story: Story, seen: Bool)] {
        let o = try await getJson("/v1/stories")
        let c = codec()
        return Json.objects(o, "items").map { item in
            (story: c.storyOf(item), seen: Json.bool(item, "seen"))
        }
    }

    /// Удалить аккаунт на сервере со всем, что в нём (нужен пароль).
    func deleteMe(_ password: String) async throws {
        let body: JSONObject = ["password": password]
        _ = try await sendJson("DELETE", "/v1/me", body, key: nil)
    }

    /// Сменить пароль на сервере; остальные устройства выходят.
    func changePassword(current: String, new: String) async throws {
        let body: JSONObject = ["current": current, "new": new]
        _ = try await sendJson("PUT", "/v1/me/password", body, key: nil)
    }

    /// Кого я заблокировал (номера на сервере).
    func blocked() async throws -> [Int] {
        let o = try await getJson("/v1/me/blocked")
        return Json.ints(o, "ids")
    }

        // MARK: - Сообщества, PRISM, «Актуальное»

    /// Сообщество с сервера: создатель — в справочник, номер — как на телефоне.
    private func group(_ o: JSONObject) -> MemoryGroup? {
        Directory.remember(Json.object(o, "ownerInfo"))
        guard var g = codec().groupOf(o) else { return nil }
        g.ownerId = Directory.local(g.ownerId)
        return g
    }

    private func groups(_ o: JSONObject) -> [MemoryGroup] {
        Json.objects(o, "items").compactMap { group($0) }
    }

    /// Поиск сообществ (q пусто — самые большие).
    func communities(_ q: String? = nil) async throws -> [MemoryGroup] {
        let trimmed = (q ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let query: [String: String] = trimmed.isEmpty ? [:] : ["q": q ?? ""]
        let o = try await getJson("/v1/communities", query)
        return groups(o)
    }

    /// Сообщества, где я состою (и свои).
    func myCommunities() async throws -> [MemoryGroup] {
        let o = try await getJson("/v1/me/communities")
        return groups(o)
    }

    func community(_ id: Int) async throws -> MemoryGroup {
        let o = try await getJson("/v1/communities/\(id)")
        guard let g = group(o) else { throw NetError(.badData, message: "Не сообщество") }
        return g
    }

    /// Новое сообщество; ответ — оно же с номером сервера.
    func createCommunity(_ g: MemoryGroup, key: String) async throws -> MemoryGroup {
        let o = try await sendJson("POST", "/v1/communities", communityBody(g), key: key)
        guard let saved = group(o) else { throw NetError(.badData, message: "Не сообщество") }
        return saved
    }

    /// Тело сообщества для сервера: без записей и того, что считает сервер.
    func communityBody(_ g: MemoryGroup) -> JSONObject {
        var o = codec().groupJson(g)
        for k in ["posts", "members", "joined", "mine", "muted", "ownerId", "id"] { o.removeValue(forKey: k) }
        return o
    }

    func communityPosts(_ id: Int, _ cursor: String?, limit: Int = Api.page) async throws -> Page<Post> {
        let o = try await getJson("/v1/communities/\(id)/posts", query(cursor, limit))
        return posts(o)
    }

    /// PRISM всех, новые сверху.
    func prisms(_ cursor: String?, limit: Int = Api.page) async throws -> Page<Prism> {
        let o = try await getJson("/v1/prisms", query(cursor, limit))
        let c = codec()
        let items: [Prism] = Json.objects(o, "items").compactMap { c.prismOf($0) }
        return Page(items: items, next: nextCursor(o))
    }

    /// «Актуальное» человека и истории в нём (даже старше суток). Номера
    /// подборок чужих людей — отрицательные: свои подборки на телефоне
    /// нумеруются с 1, так они не пересекутся.
    func highlights(_ userId: Int, own: Bool = false) async throws -> (highlights: [Highlight], stories: [Story]) {
        let o = try await getJson("/v1/users/\(userId)/highlights")
        let c = codec()
        var hs: [Highlight] = []
        var order: [Int64] = []
        var stories: [Int64: Story] = [:]
        for (i, item) in Json.objects(o, "items").enumerated() {
            let h = c.highlightOf(item)
            let base: Int64 = Int64(userId) * 1000 + Int64(i) + 1
            let id: Int64 = own ? h.id : -base
            hs.append(Highlight(id: id, ownerId: Directory.local(h.ownerId), title: h.title, storyIds: h.storyIds, coverId: h.coverId))
            for so in Json.objects(item, "storyList") {
                let st = c.storyOf(so)
                if stories[st.id] == nil { order.append(st.id) }
                stories[st.id] = st
            }
        }
        let list: [Story] = order.compactMap { stories[$0] }
        return (highlights: hs, stories: list)
    }

    /// Номер «Личного» на сервере (создаётся при первом обращении).
    func personalChatId() async throws -> Int {
        let o = try await sendJson("POST", "/v1/chats/self", [:], key: nil)
        return Json.int(o, "id")
    }

    /// Сообщения «Личного» — JSON как есть (с полем device), новые сверху, страницами
    /// по 100 (больше сервер не отдаёт). complete — дошли до самого старого.
    func personalMessages(maxPages: Int = 30) async throws -> (items: [JSONObject], complete: Bool) {
        var out: [JSONObject] = []
        var cursor: String? = nil
        for _ in 0..<maxPages {
            let o = try await getJson("/v1/chats/self/messages", query(cursor, 100))
            out += Json.objects(o, "items")
            cursor = nextCursor(o)
            if cursor == nil { return (items: out, complete: true) }
        }
        return (items: out, complete: false)
    }

    /// Мои переписки на сервере (личные и группы) — JSON как есть.
    func chats() async throws -> [JSONObject] {
        let o = try await getJson("/v1/chats")
        return Json.objects(o, "items")
    }

    /// Скачать загруженный файл (GET /v1/uploads/{id}) — фото чужой записи или сообщения.
    func download(_ path: String) async throws -> Data {
        let request = HttpRequest(method: "GET", path: path, headers: ["Accept": "*/*"])
        let r = try await call(request)
        return r.body
    }

    private func getJson(_ path: String, _ query: [String: String] = [:]) async throws -> JSONObject {
        let r = try await call(HttpRequest(method: "GET", path: path, query: query))
        return try parse(r)
    }

    private func sendJson(_ method: String, _ path: String, _ body: JSONObject, key: String?) async throws -> JSONObject {
        var headers: [String: String] = [:]
        if let key { headers["Idempotency-Key"] = key }
        let request = HttpRequest(method: method, path: path, headers: headers, body: Json.data(body), contentType: Self.json)
        let r = try await call(request)
        if r.body.isEmpty { return [:] }
        return try parse(r)
    }

    private func parse(_ r: HttpResponse) throws -> JSONObject {
        guard let o = Json.parse(r.body) else { throw NetError(.badData, code: r.code, message: "Не JSON") }
        return o
    }

    private func query(_ cursor: String?, _ limit: Int) -> [String: String] {
        var q: [String: String] = ["limit": String(limit)]
        if let cursor { q["cursor"] = cursor }
        return q
    }

    /// Курсор следующей страницы: null, пусто или нет — дальше ничего.
    private func nextCursor(_ o: JSONObject) -> String? {
        if Json.isNull(o, "next") { return nil }
        let next = Json.string(o, "next")
        return next.isEmpty ? nil : next
    }

    private func posts(_ o: JSONObject) -> Page<Post> {
        let c = codec()
        let items = Json.objects(o, "items").compactMap { c.postOf($0) }
        return Page(items: items, next: nextCursor(o))
    }

    // MARK: - Записи

    /// Лента: новые сверху, по limit штук; cursor — из прошлой страницы.
    func feed(_ cursor: String?, limit: Int = Api.page) async throws -> Page<Post> {
        let o = try await getJson("/v1/feed", query(cursor, limit))
        return posts(o)
    }

    func userPosts(_ userId: Int, _ cursor: String?, limit: Int = Api.page) async throws -> Page<Post> {
        let o = try await getJson("/v1/users/\(userId)/posts", query(cursor, limit))
        return posts(o)
    }

    /// Опубликовать. media — уже загруженные файлы: путь вложения заменён
    /// адресом загрузки (Upload-Location tus). Ответ — запись с номером сервера.
    func createPost(_ post: Post, key: String) async throws -> Post {
        let c = codec()
        let o = try await sendJson("POST", "/v1/posts", c.postJson(post), key: key)
        guard let saved = c.postOf(o) else { throw NetError(.badData, message: "Не запись") }
        return saved
    }

    /// Чек-ины друзей, где меня отметили «вместе с», а я ещё не ответил.
    func witnessRequests() async throws -> [Post] {
        posts(try await getJson("/v1/me/witness")).items
    }

    /// Мои отложенные записи — ещё не вышли, видны только мне.
    func scheduled() async throws -> [Post] {
        posts(try await getJson("/v1/me/scheduled")).items
    }

    /// Живой чат группы: последние (или новее after) и сколько участников на связи.
    func communityChat(_ id: Int, after: Int64 = 0) async throws -> (items: [RoomMessage], online: Int) {
        let o = try await getJson("/v1/communities/\(id)/chat" + (after > 0 ? "?after=\(after)" : ""))
        return (Json.objects(o, "items").map(LiveChat.of), Json.int(o, "online"))
    }

    /// Статистика автора за days дней; часы — в местное время.
    func stats(days: Int, offsetHours: Int) async throws -> AuthorStats {
        AuthorStatsMath.parse(try await getJson("/v1/me/stats", ["days": "\(days)"]), offsetHours: offsetHours)
    }

    /// «Мгновения»: мои и тех, на кого я подписан, за сутки.
    func moments() async throws -> [Moment] {
        let o = try await getJson("/v1/moments")
        return Json.objects(o, "items").map { m in
            _ = Directory.remember(Json.object(m, "authorInfo"))
            return Moment(userId: Directory.local(Json.int(m, "user")), text: Json.string(m, "text"),
                          emoji: Json.string(m, "emoji"), createdAt: Json.date(Json.long(m, "createdAt")) ?? Date())
        }
    }

    /// Серия целиком: части, которые мне видны, по порядку; жду ли продолжения.
    func series(_ id: Int64) async throws -> (posts: [Post], following: Bool) {
        let o = try await getJson("/v1/series/\(id)")
        return (posts(o).items, Json.bool(o, "following"))
    }

    // MARK: - Заметки читателей

    /// Заметки к записи (показанные сверху) и можно ли мне написать свою.
    func notes(_ postId: Int64) async throws -> (items: [NoteItem], canWrite: Bool) {
        let o = try await getJson("/v1/posts/\(postId)/notes")
        return (Json.objects(o, "items").map(ReaderNotes.parse), Json.bool(o, "canWrite"))
    }

    func addNote(_ postId: Int64, text: String, source: String, key: String) async throws -> NoteItem {
        ReaderNotes.parse(try await sendJson("POST", "/v1/posts/\(postId)/notes", ["text": text, "source": source], key: key))
    }

    /// helpful: true/false — оценить, nil — снять оценку.
    func rateNote(_ noteId: Int64, helpful: Bool?) async throws -> NoteItem {
        if let helpful {
            return ReaderNotes.parse(try await sendJson("PUT", "/v1/notes/\(noteId)/rating", ["helpful": helpful], key: nil))
        }
        return ReaderNotes.parse(try await sendJson("DELETE", "/v1/notes/\(noteId)/rating", [:], key: nil))
    }

    func deleteNote(_ noteId: Int64) async throws {
        _ = try await sendJson("DELETE", "/v1/notes/\(noteId)", [:], key: nil)
    }

    /// Одна запись — свежая (например, когда под ней появилась заметка).
    func post(_ postId: Int64) async throws -> Post? {
        codec().postOf(try await getJson("/v1/posts/\(postId)"))
    }

    /// «Капсулы встречи»: отправленные и полученные (запечатанные мне — без текста).
    func capsules() async throws -> [MeetingCapsule] {
        let o = try await getJson("/v1/capsules")
        return Json.objects(o, "items").compactMap { ApiCodec.capsuleOf($0) }
    }

    func like(_ postId: Int64, liked: Bool, key: String) async throws {
        _ = try await sendJson(liked ? "PUT" : "DELETE", "/v1/posts/\(postId)/like", [:], key: key)
    }

    // MARK: - Переписка

    /// История переписки: от новых к старым, cursor — номер последнего отданного.
    func messages(_ chatId: Int, _ cursor: String?, limit: Int = Api.page) async throws -> Page<Message> {
        let o = try await getJson("/v1/chats/\(chatId)/messages", query(cursor, limit))
        let c = codec()
        let items = Json.objects(o, "items").compactMap { c.messageOf($0) }
        return Page(items: items, next: nextCursor(o))
    }

    /// Любой запрос из очереди (группы, «прочитано», профиль): метод, путь, тело.
    func send(_ method: String, _ path: String, body: JSONObject?, key: String) async throws -> JSONObject {
        guard let body else {
            let r = try await call(HttpRequest(method: method, path: path, headers: ["Idempotency-Key": key]))
            if r.body.isEmpty { return [:] }
            return try parse(r)
        }
        return try await sendJson(method, path, body, key: key)
    }

    /// Сообщение как есть (JSON) — ответ сервера тоже JSON: с номером и sentAt.
    func sendRaw(_ chatId: Int, _ message: JSONObject, key: String) async throws -> JSONObject {
        try await sendJson("POST", "/v1/chats/\(chatId)/messages", message, key: key)
    }

    func sendMessage(_ chatId: Int, _ message: Message, key: String) async throws -> Message {
        let c = codec()
        let o = try await sendJson("POST", "/v1/chats/\(chatId)/messages", c.messageJson(message), key: key)
        guard let saved = c.messageOf(o) else { throw NetError(.badData, message: "Не сообщение") }
        return saved
    }
}

/// Записи и сообщения ⇄ JSON в формате Android (StateStore.Codec в
/// StateStore.kt): автор и собеседник — номером, время — мс с 1970 (0 —
/// нет), вид вложения — «Photo»/«Video»/«Document», файл — «path». Сохранение
/// на iPhone (Codable) — своё; это — только для сети.
struct ApiCodec {
    let me: User

    private func person(_ raw: Int) -> User {
        // Свой номер на сервере — это я
        let id = Directory.local(raw)
        if id == me.id { return me }
        return Demo.person(id) ?? User(id: id, name: "Неизвестный", handle: "unknown")
    }

    /// «12:05» по часам телефона; 0 — пусто.
    static func clockTime(_ ms: Int64) -> String {
        if ms <= 0 { return "" }
        let at = Date(timeIntervalSince1970: Double(ms) / 1000)
        return clockFormatter.string(from: at)
    }

    /// Один на всё приложение: создавать форматтер на каждое сообщение дорого.
    /// Пояс и язык — текущие (autoupdating), как Locale.getDefault() на Android.
    private static let clockFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale.autoupdatingCurrent
        f.timeZone = TimeZone.autoupdatingCurrent
        f.dateFormat = "HH:mm"
        return f
    }()

    // MARK: Вложения

    static func kindName(_ kind: MediaKind) -> String {
        switch kind {
        case .photo: return "Photo"
        case .video: return "Video"
        case .document: return "Document"
        }
    }

    static func kindOf(_ name: String) -> MediaKind? {
        switch name.lowercased() {
        case "photo": return .photo
        case "video": return .video
        case "document": return .document
        default: return nil
        }
    }

    func attachmentJson(_ a: Attachment) -> JSONObject {
        var o: JSONObject = [:]
        o["id"] = a.id
        o["kind"] = Self.kindName(a.kind)
        o["path"] = a.fileName
        o["name"] = a.name
        o["size"] = a.size
        o["mime"] = ""
        o["voice"] = a.voice
        o["durationMs"] = a.durationMs ?? 0
        o["waveform"] = a.waveform ?? []
        o["sticker"] = a.sticker
        o["animation"] = a.animation
        o["frames"] = a.frames
        o["fps"] = a.fps
        var tags: [JSONObject] = []
        for tag in a.tags {
            var t: JSONObject = [:]
            t["user"] = tag.userId
            t["x"] = tag.x
            t["y"] = tag.y
            tags.append(t)
        }
        o["tags"] = tags
        if !a.caption.isEmpty { o["caption"] = a.caption }
        return o
    }

    func attachmentOf(_ o: JSONObject) -> Attachment? {
        let id = Json.string(o, "id")
        let path = Json.string(o, "path")
        guard o["id"] != nil, o["path"] != nil, let kind = Self.kindOf(Json.string(o, "kind")) else { return nil }
        var a = Attachment(id: id, kind: kind, fileName: path)
        a.name = Json.string(o, "name")
        a.size = Json.long(o, "size")
        a.voiceFlag = Json.bool(o, "voice") ? true : nil
        let duration = Json.long(o, "durationMs")
        a.durationMs = duration > 0 ? duration : nil
        let wave = Json.ints(o, "waveform")
        a.waveform = wave.isEmpty ? nil : wave
        a.stickerFlag = Json.bool(o, "sticker") ? true : nil
        a.animation = Json.string(o, "animation")
        a.frames = Json.strings(o, "frames")
        a.fps = Json.int(o, "fps")
        a.tags = Json.objects(o, "tags").map { t in
            PhotoTag(userId: Json.int(t, "user"), x: Json.double(t, "x", 0.5), y: Json.double(t, "y", 0.5))
        }
        a.caption = Json.string(o, "caption")
        return a
    }

    // MARK: Мелкие части

    private func placeJson(_ p: SharedPlace) -> JSONObject {
        ["lat": p.lat, "lon": p.lon, "title": p.title]
    }

    private func placeOf(_ o: JSONObject) -> SharedPlace {
        SharedPlace(lat: Json.double(o, "lat"), lon: Json.double(o, "lon"), title: Json.string(o, "title"))
    }

    /// Целиком отправленное: автор — номером на сервере (Directory.remote), как у Android.
    private func sharedJson(_ sh: SharedFrom) -> JSONObject {
        var o: JSONObject = [:]
        o["kind"] = sh.kind
        o["sourceId"] = sh.sourceId
        o["authorId"] = Directory.remote(sh.authorId)
        o["authorName"] = sh.authorName
        o["authorHandle"] = sh.authorHandle
        o["createdAt"] = sh.createdAt
        o["checkIn"] = sh.checkIn.map { checkInJson($0) as Any } ?? NSNull()
        o["music"] = sh.music
        o["bg"] = sh.bg
        o["seed"] = sh.seed
        return o
    }

    private func sharedOf(_ o: JSONObject) -> SharedFrom {
        var sh = SharedFrom(kind: Json.string(o, "kind"), sourceId: Json.long(o, "sourceId"),
                            authorId: Directory.local(Json.int(o, "authorId")), authorName: Json.string(o, "authorName"))
        sh.authorHandle = Json.string(o, "authorHandle")
        sh.createdAt = Json.long(o, "createdAt")
        sh.checkIn = Json.object(o, "checkIn").flatMap { checkInOf($0) }
        sh.music = Json.string(o, "music")
        sh.bg = Json.int(o, "bg", -1)
        sh.seed = Json.int(o, "seed")
        return sh
    }

    private func checkInJson(_ c: CheckIn) -> JSONObject {
        var o: JSONObject = [:]
        o["activity"] = c.activity
        o["emoji"] = c.emoji
        o["title"] = c.title
        o["subject"] = c.subject
        o["amount"] = c.amount
        o["unit"] = c.unit
        o["rating"] = c.rating
        o["status"] = c.status
        o["minutes"] = c.minutes
        o["with"] = c.with.map { Directory.remote($0) }
        o["witnessed"] = c.witnessed.map { Directory.remote($0) }
        return o
    }

    private func checkInOf(_ o: JSONObject) -> CheckIn? {
        guard o["activity"] != nil else { return nil }
        var c = CheckIn(activity: Json.string(o, "activity"), emoji: Json.string(o, "emoji"), title: Json.string(o, "title"))
        c.subject = Json.string(o, "subject")
        c.amount = Json.double(o, "amount")
        c.unit = Json.string(o, "unit")
        c.rating = Json.int(o, "rating")
        c.status = Json.string(o, "status")
        c.minutes = Json.int(o, "minutes")
        // Свой номер на сервере — это я
        c.with = uniqueIds(Json.ints(o, "with"))
        c.witnessed = uniqueIds(Json.ints(o, "witnessed"))
        return c
    }

    private func uniqueIds(_ raw: [Int]) -> [Int] {
        var seen = Set<Int>()
        return raw.map { Directory.local($0) }.filter { $0 != 0 && seen.insert($0).inserted }
    }

    private func pollJson(_ p: Poll) -> JSONObject {
        var o: JSONObject = [:]
        o["id"] = p.id
        o["question"] = p.question
        o["multiple"] = p.multiple
        o["closed"] = p.closed
        o["mine"] = p.mine.sorted()
        var options: [JSONObject] = []
        for option in p.options {
            let item: JSONObject = ["text": option.text, "votes": option.votes]
            options.append(item)
        }
        o["options"] = options
        return o
    }

    private func pollOf(_ o: JSONObject) -> Poll {
        let options = Json.objects(o, "options").map { PollOption(text: Json.string($0, "text"), votes: Json.int($0, "votes")) }
        var p = Poll(id: Json.long(o, "id"), question: Json.string(o, "question"), options: options)
        p.multiple = Json.bool(o, "multiple")
        p.mine = Set(Json.ints(o, "mine"))
        p.closed = Json.bool(o, "closed")
        return p
    }

    private func postRefJson(_ r: PostRef) -> JSONObject {
        var o: JSONObject = [:]
        o["postId"] = r.postId
        o["author"] = r.authorId
        o["name"] = r.authorName
        o["text"] = r.text
        o["photo"] = r.photo
        o["seed"] = r.seed
        o["createdAt"] = Json.ms(r.createdAt)
        return o
    }

    private func postRefOf(_ o: JSONObject) -> PostRef {
        var r = PostRef(postId: Json.long(o, "postId"), authorId: Json.int(o, "author"),
                        authorName: Json.string(o, "name"), text: Json.string(o, "text"))
        r.photo = Json.string(o, "photo")
        r.seed = Json.int(o, "seed")
        r.createdAt = Json.date(Json.long(o, "createdAt"))
        return r
    }

    private func storyRefJson(_ r: StoryRef) -> JSONObject {
        var o: JSONObject = [:]
        o["storyId"] = r.storyId
        o["author"] = r.authorId
        o["preview"] = r.preview
        o["seed"] = r.seed
        o["photo"] = r.photo
        o["bg"] = r.bg
        return o
    }

    private func storyRefOf(_ o: JSONObject) -> StoryRef {
        var r = StoryRef(storyId: Json.long(o, "storyId"), authorId: Json.int(o, "author"), preview: Json.string(o, "preview"))
        r.seed = Json.int(o, "seed")
        r.photo = Json.string(o, "photo")
        r.bg = Json.int(o, "bg")
        return r
    }

    private func callJson(_ c: CallRecord) -> JSONObject {
        var o: JSONObject = [:]
        o["id"] = c.id
        o["peer"] = c.peerId
        o["video"] = c.video
        o["outgoing"] = c.outgoing
        o["at"] = Json.ms(c.at)
        o["durationMs"] = c.durationMs
        o["missed"] = c.missed
        o["declined"] = c.declined
        return o
    }

    private func callOf(_ o: JSONObject) -> CallRecord {
        let at = Date(timeIntervalSince1970: Double(Json.long(o, "at")) / 1000)
        var c = CallRecord(id: Json.long(o, "id"), peerId: Json.int(o, "peer"), video: Json.bool(o, "video"),
                           outgoing: Json.bool(o, "outgoing"), at: at)
        c.durationMs = Json.long(o, "durationMs")
        c.missed = Json.bool(o, "missed")
        c.declined = Json.bool(o, "declined")
        return c
    }

    func commentJson(_ c: Comment) -> JSONObject {
        var o: JSONObject = [:]
        o["id"] = c.id
        o["author"] = c.author.id
        o["text"] = c.text
        o["minutesAgo"] = c.minutesAgo
        o["createdAt"] = Json.ms(c.createdAt)
        o["likes"] = c.likes
        o["liked"] = c.liked
        if let replyTo = c.replyTo { o["replyTo"] = replyTo }
        o["sticker"] = c.sticker.map { attachmentJson($0) as Any } ?? NSNull()
        o["media"] = c.media.map { attachmentJson($0) }
        return o
    }

    func commentOf(_ o: JSONObject) -> Comment? {
        guard o["id"] != nil, o["author"] != nil else { return nil }
        Directory.remember(Json.object(o, "authorInfo"))
        var c = Comment(id: Json.long(o, "id"), author: person(Json.int(o, "author")), text: Json.string(o, "text"))
        c.minutesAgo = Json.int(o, "minutesAgo")
        c.createdAt = Json.date(Json.long(o, "createdAt"))
        c.likes = Json.int(o, "likes")
        c.liked = Json.bool(o, "liked")
        let reply = Json.string(o, "replyTo")
        c.replyTo = reply.isEmpty ? nil : reply
        c.sticker = Json.object(o, "sticker").flatMap { attachmentOf($0) }
        c.media = Json.objects(o, "media").compactMap { attachmentOf($0) }
        return c
    }

    // MARK: Сообщества

    func backdropJson(_ b: Backdrop) -> JSONObject {
        ["style": b.style, "photo": b.photo, "dim": b.dim]
    }

    func backdropOf(_ o: JSONObject) -> Backdrop {
        var b = Backdrop()
        b.style = Json.string(o, "style", BackdropStyle.cosmos.id)
        b.photo = Json.string(o, "photo")
        b.dim = Json.double(o, "dim", 0.35)
        return b
    }

    func productJson(_ p: Product) -> JSONObject {
        var o: JSONObject = [:]
        o["id"] = p.id
        o["title"] = p.title
        o["price"] = p.price
        o["description"] = p.description
        o["photos"] = p.photos.map { attachmentJson($0) }
        o["category"] = p.category
        o["inStock"] = p.inStock
        o["url"] = p.url
        o["seed"] = p.seed
        return o
    }

    func productOf(_ o: JSONObject) -> Product {
        var p = Product(id: Json.long(o, "id"), title: Json.string(o, "title"))
        p.price = Json.long(o, "price")
        p.description = Json.string(o, "description")
        p.photos = Json.objects(o, "photos").compactMap { attachmentOf($0) }
        p.category = Json.string(o, "category")
        p.inStock = Json.bool(o, "inStock", true)
        p.url = Json.string(o, "url")
        p.seed = Json.int(o, "seed")
        return p
    }

    private func infoJson(_ i: GroupInfo) -> JSONObject {
        var o: JSONObject = [:]
        o["about"] = i.about
        o["website"] = i.website
        o["phone"] = i.phone
        o["email"] = i.email
        o["address"] = i.address
        o["hours"] = i.hours
        return o
    }

    private func infoOf(_ o: JSONObject) -> GroupInfo {
        var i = GroupInfo()
        i.about = Json.string(o, "about")
        i.website = Json.string(o, "website")
        i.phone = Json.string(o, "phone")
        i.email = Json.string(o, "email")
        i.address = Json.string(o, "address")
        i.hours = Json.string(o, "hours")
        return i
    }

    /// Сообщество (группа) — тем же JSON, что у Android (StateStore.Codec.group).
    func groupJson(_ g: MemoryGroup) -> JSONObject {
        var o: JSONObject = [:]
        o["id"] = g.id
        o["name"] = g.name
        o["description"] = g.description
        o["topic"] = g.topic
        o["members"] = g.members
        o["seed"] = g.seed
        o["joined"] = g.joined
        o["mine"] = g.mine
        o["muted"] = g.muted
        o["cover"] = g.cover.map { attachmentJson($0) as Any } ?? NSNull()
        o["pinnedPostId"] = g.pinnedPostId.map { $0 as Any } ?? NSNull()
        o["onlyOwnerPosts"] = g.onlyOwnerPosts
        o["ownerId"] = g.ownerId
        o["info"] = infoJson(g.info)
        o["shop"] = g.shop.map { productJson($0) }
        o["backdrop"] = g.backdrop.map { backdropJson($0) as Any } ?? NSNull()
        o["accent"] = g.accent
        o["posts"] = g.posts.map { postJson($0) }
        return o
    }

    func groupOf(_ o: JSONObject) -> MemoryGroup? {
        guard o["id"] != nil, o["name"] is String else { return nil }
        var g = MemoryGroup(id: Json.int(o, "id"), name: Json.string(o, "name"), description: Json.string(o, "description"),
                            topic: Json.string(o, "topic"), members: Json.int(o, "members"), seed: Json.int(o, "seed"))
        g.joined = Json.bool(o, "joined")
        g.mine = Json.bool(o, "mine")
        g.posts = Json.objects(o, "posts").compactMap { postOf($0) }
        // «Без звука» и «пишет только создатель» — необязательные: нет — nil, как в сохранении
        if Json.bool(o, "muted") { g.muted = true }
        g.cover = Json.object(o, "cover").flatMap { attachmentOf($0) }
        g.pinnedPostId = Json.isNull(o, "pinnedPostId") ? nil : Json.long(o, "pinnedPostId")
        if Json.bool(o, "onlyOwnerPosts") { g.onlyOwnerPosts = true }
        g.ownerId = Json.int(o, "ownerId")
        g.info = Json.object(o, "info").map { infoOf($0) } ?? GroupInfo()
        g.shop = Json.objects(o, "shop").map { productOf($0) }
        g.backdrop = Json.object(o, "backdrop").map { backdropOf($0) }
        g.accent = Json.string(o, "accent")
        return g
    }

    // MARK: PRISM и «Актуальное»

    func prismJson(_ p: Prism) -> JSONObject {
        var o: JSONObject = [:]
        o["id"] = p.id
        o["author"] = p.author.id
        o["caption"] = p.caption
        o["music"] = p.music
        o["seed"] = p.seed
        o["likes"] = p.likes
        o["comments"] = p.comments
        o["liked"] = p.liked
        o["durationMs"] = Int64(p.durationMs)
        o["saved"] = p.saved
        o["video"] = p.video.map { attachmentJson($0) as Any } ?? NSNull()
        o["cover"] = p.cover.map { attachmentJson($0) as Any } ?? NSNull()
        o["createdAt"] = Json.ms(p.createdAt)
        o["commentList"] = p.commentList.map { commentJson($0) }
        o["outboxKey"] = p.outboxKey
        return o
    }

    /// PRISM с сервера: автор — в справочник (authorInfo).
    func prismOf(_ o: JSONObject) -> Prism? {
        guard o["id"] != nil, o["author"] != nil, o["caption"] is String else { return nil }
        Directory.remember(Json.object(o, "authorInfo"))
        var p = Prism(id: Json.long(o, "id"), author: person(Json.int(o, "author")), caption: Json.string(o, "caption"),
                      music: Json.string(o, "music"), seed: Json.int(o, "seed"), likes: Json.int(o, "likes"),
                      comments: Json.int(o, "comments"))
        p.liked = Json.bool(o, "liked")
        p.durationMs = Json.double(o, "durationMs", 9_000)
        p.saved = Json.bool(o, "saved")
        p.commentList = Json.objects(o, "commentList").compactMap { commentOf($0) }
        p.video = Json.object(o, "video").flatMap { attachmentOf($0) }
        p.cover = Json.object(o, "cover").flatMap { attachmentOf($0) }
        p.createdAt = Json.date(Json.long(o, "createdAt"))
        p.outboxKey = Json.string(o, "outboxKey")
        return p
    }

    /// Подборка «Актуального»: id, owner, title, stories, cover — как у Android.
    func highlightOf(_ o: JSONObject) -> Highlight {
        let stories: [Int64] = (o["stories"] as? [Any] ?? []).compactMap { ($0 as? NSNumber)?.int64Value }
        let cover = Json.long(o, "cover")
        return Highlight(id: Json.long(o, "id"), ownerId: Json.int(o, "owner"), title: Json.string(o, "title"),
                         storyIds: stories, coverId: cover == 0 ? nil : cover)
    }

    // MARK: Истории

    func storyJson(_ s: Story) -> JSONObject {
        var o: JSONObject = [:]
        o["id"] = s.id
        o["author"] = s.authorId
        o["createdAt"] = Json.ms(s.createdAt)
        o["media"] = s.media.map { attachmentJson($0) as Any } ?? NSNull()
        o["text"] = s.text
        o["bg"] = s.bg
        o["seed"] = s.seed
        o["close"] = s.closeFriends
        var views: [JSONObject] = []
        for v in s.views {
            let item: JSONObject = ["user": v.userId, "at": Json.ms(v.at), "liked": v.liked]
            views.append(item)
        }
        o["views"] = views
        return o
    }

    /// Автор и зрители с сервера: свой номер — это я (Directory.local).
    func storyOf(_ o: JSONObject) -> Story {
        Directory.remember(Json.object(o, "authorInfo"))
        let at = Date(timeIntervalSince1970: Double(Json.long(o, "createdAt")) / 1000)
        var s = Story(id: Json.long(o, "id"), authorId: Directory.local(Json.int(o, "author")), createdAt: at)
        s.media = Json.object(o, "media").flatMap { attachmentOf($0) }
        s.text = Json.string(o, "text")
        s.bg = Json.int(o, "bg")
        s.seed = Json.int(o, "seed")
        s.closeFriends = Json.bool(o, "close")
        s.views = Json.objects(o, "views").map { v in
            let seen = Date(timeIntervalSince1970: Double(Json.long(v, "at")) / 1000)
            return StoryView(userId: Directory.local(Json.int(v, "user")), at: seen, liked: Json.bool(v, "liked"))
        }
        return s
    }

    // MARK: Записи

    func postJson(_ p: Post) -> JSONObject {
        var o: JSONObject = [:]
        o["id"] = p.id
        o["author"] = p.author.id
        o["text"] = p.text
        o["minutesAgo"] = p.minutesAgo
        o["artSeed"] = p.artSeed.map { $0 as Any } ?? NSNull()
        o["likes"] = p.likes
        o["liked"] = p.liked
        o["comments"] = p.comments
        o["createdAt"] = Json.ms(p.createdAt)
        o["editedAt"] = Json.ms(p.editedAt)
        o["repostOf"] = p.repostOf.map { postRefJson($0) as Any } ?? NSNull()
        o["reposts"] = p.reposts
        o["place"] = p.place.map { placeJson($0) as Any } ?? NSNull()
        o["outboxKey"] = p.outboxKey
        o["commentsOff"] = p.commentsOff
        o["publishAt"] = Json.ms(p.publishAt)
        o["series"] = p.series.map { s -> Any in
            ["id": s.id, "title": s.title, "part": s.part, "following": s.following] as JSONObject
        } ?? NSNull()
        o["checkIn"] = p.checkIn.map { checkInJson($0) as Any } ?? NSNull()
        o["poll"] = p.poll.map { pollJson($0) as Any } ?? NSNull()
        o["media"] = p.media.map { attachmentJson($0) }
        o["commentList"] = p.commentList.map { commentJson($0) }
        return o
    }

    func postOf(_ o: JSONObject) -> Post? {
        guard o["id"] != nil, o["author"] != nil, o["text"] is String else { return nil }
        Directory.remember(Json.object(o, "authorInfo"))
        // Отмеченные «вместе с» — чтобы показать их имена
        Json.objects(o, "withInfo").forEach { Directory.remember($0) }
        var p = Post(id: Json.long(o, "id"), author: person(Json.int(o, "author")),
                     text: Json.string(o, "text"), minutesAgo: Json.int(o, "minutesAgo"))
        p.artSeed = Json.isNull(o, "artSeed") ? nil : Json.int(o, "artSeed")
        p.likes = Json.int(o, "likes")
        p.liked = Json.bool(o, "liked")
        p.comments = Json.int(o, "comments")
        p.media = Json.objects(o, "media").compactMap { attachmentOf($0) }
        p.commentList = Json.objects(o, "commentList").compactMap { commentOf($0) }
        p.createdAt = Json.date(Json.long(o, "createdAt"))
        p.checkIn = Json.object(o, "checkIn").flatMap { checkInOf($0) }
        p.poll = Json.object(o, "poll").map { pollOf($0) }
        p.editedAt = Json.date(Json.long(o, "editedAt"))
        p.repostOf = Json.object(o, "repostOf").map { postRefOf($0) }
        p.reposts = Json.int(o, "reposts")
        p.place = Json.object(o, "place").map { placeOf($0) }
        p.outboxKey = Json.string(o, "outboxKey")
        p.commentsOff = Json.bool(o, "commentsOff")
        p.publishAt = Json.date(Json.long(o, "publishAt"))
        p.series = Json.object(o, "series").flatMap { s -> SeriesRef? in
            let id = Json.long(s, "id")
            return id > 0 ? SeriesRef(id: id, title: Json.string(s, "title"), part: max(1, Json.int(s, "part")), following: Json.bool(s, "following")) : nil
        }
        p.note = Json.object(o, "note").flatMap { n -> ReaderNote? in
            let text = Json.string(n, "text")
            return text.isEmpty ? nil : ReaderNote(id: Json.long(n, "id"), text: text, source: Json.string(n, "source"))
        }
        return p
    }

    // MARK: Сообщения

    func messageJson(_ m: Message) -> JSONObject {
        var o: JSONObject = [:]
        o["id"] = m.id
        o["fromMe"] = m.fromMe
        o["text"] = m.text
        o["time"] = m.time
        o["attachments"] = m.attachments.map { attachmentJson($0) }
        if let r = m.replyTo {
            let reply: JSONObject = ["messageId": r.messageId, "author": r.author, "preview": r.preview]
            o["replyTo"] = reply
        } else {
            o["replyTo"] = NSNull()
        }
        o["forwardedFrom"] = m.forwardedFrom.map { $0 as Any } ?? NSNull()
        o["poll"] = m.poll.map { pollJson($0) as Any } ?? NSNull()
        o["place"] = m.place.map { placeJson($0) as Any } ?? NSNull()
        if let p = m.product {
            var product: JSONObject = [:]
            product["groupId"] = p.groupId
            product["productId"] = p.productId
            product["title"] = p.title
            product["price"] = p.price
            product["photo"] = p.photo
            product["seed"] = p.seed
            o["product"] = product
        } else {
            o["product"] = NSNull()
        }
        o["secret"] = m.secret
        o["expiresAt"] = Json.ms(m.expiresAt)
        o["story"] = m.story.map { storyRefJson($0) as Any } ?? NSNull()
        o["post"] = m.post.map { postRefJson($0) as Any } ?? NSNull()
        o["call"] = m.call.map { callJson($0) as Any } ?? NSNull()
        o["shared"] = m.shared.map { sharedJson($0) as Any } ?? NSNull()
        o["pending"] = m.pending
        o["authorId"] = m.authorId
        o["delivered"] = m.delivered
        o["readBy"] = m.readBy
        o["sentAt"] = m.sentAt
        return o
    }

    func messageOf(_ o: JSONObject) -> Message? {
        guard o["id"] != nil, o["fromMe"] != nil, o["text"] is String else { return nil }
        Directory.remember(Json.object(o, "authorInfo"))
        // С сервера время приходит числом (sentAt): «12:05» — по часам этого телефона
        let given = Json.string(o, "time")
        let time: String = given.isEmpty ? Self.clockTime(Json.long(o, "sentAt")) : given
        var m = Message(id: Json.long(o, "id"), fromMe: Json.bool(o, "fromMe"),
                        text: Json.string(o, "text"), time: time)
        m.attachments = Json.objects(o, "attachments").compactMap { attachmentOf($0) }
        if let r = Json.object(o, "replyTo"), r["messageId"] != nil {
            m.replyTo = ReplyRef(messageId: Json.long(r, "messageId"), author: Json.string(r, "author"), preview: Json.string(r, "preview"))
        }
        m.forwardedFrom = Json.isNull(o, "forwardedFrom") ? nil : Json.string(o, "forwardedFrom")
        m.poll = Json.object(o, "poll").map { pollOf($0) }
        m.place = Json.object(o, "place").map { placeOf($0) }
        if let p = Json.object(o, "product") {
            var product = ProductRef(groupId: Json.int(p, "groupId"), productId: Json.long(p, "productId"),
                                     title: Json.string(p, "title"), price: Json.long(p, "price"))
            product.photo = Json.string(p, "photo")
            product.seed = Json.int(p, "seed")
            m.product = product
        }
        m.secret = Json.bool(o, "secret")
        m.expiresAt = Json.date(Json.long(o, "expiresAt"))
        m.story = Json.object(o, "story").map { storyRefOf($0) }
        m.post = Json.object(o, "post").map { postRefOf($0) }
        m.call = Json.object(o, "call").map { callOf($0) }
        m.shared = Json.object(o, "shared").map { sharedOf($0) }
        m.pending = Json.bool(o, "pending")
        m.authorId = Directory.local(Json.int(o, "authorId"))
        m.delivered = Json.bool(o, "delivered")
        m.readBy = Json.ints(o, "readBy")
        m.sentAt = Json.long(o, "sentAt")
        return m
    }

    // MARK: Приватность (профиль на сервере, /v1/me)

    /// Имена — как у Android (Audience.name): Everyone, Following, Nobody.
    static func audienceName(_ a: Audience) -> String {
        switch a {
        case .everyone: return "Everyone"
        case .following: return "Following"
        case .nobody: return "Nobody"
        }
    }

    static func audienceOf(_ name: String) -> Audience {
        switch name {
        case "Following": return .following
        case "Nobody": return .nobody
        default: return .everyone
        }
    }

    func privacyJson(_ p: Privacy) -> JSONObject {
        var o: JSONObject = [:]
        o["profileInfo"] = Self.audienceName(p.profileInfo)
        o["followLists"] = Self.audienceName(p.followLists)
        o["messages"] = Self.audienceName(p.messages)
        o["comments"] = Self.audienceName(p.comments)
        o["showOnline"] = p.showOnline
        o["showBirthday"] = p.showBirthday
        o["closedProfile"] = p.closedProfile
        o["personalRecs"] = p.personalRecs
        o["calls"] = Self.audienceName(p.calls)
        o["hiddenWords"] = p.hiddenWords
        o["hideOffensive"] = p.hideOffensive
        o["hideSpam"] = p.hideSpam
        return o
    }

    func privacyOf(_ o: JSONObject) -> Privacy {
        var p = Privacy()
        p.profileInfo = Self.audienceOf(Json.string(o, "profileInfo"))
        p.followLists = Self.audienceOf(Json.string(o, "followLists"))
        p.messages = Self.audienceOf(Json.string(o, "messages"))
        p.comments = Self.audienceOf(Json.string(o, "comments"))
        p.showOnline = Json.bool(o, "showOnline", true)
        p.showBirthday = Json.bool(o, "showBirthday", true)
        p.closedProfile = Json.bool(o, "closedProfile", false)
        p.personalRecs = Json.bool(o, "personalRecs", true)
        p.calls = Self.audienceOf(Json.string(o, "calls"))
        p.hiddenWords = Json.strings(o, "hiddenWords")
        p.hideOffensive = Json.bool(o, "hideOffensive", true)
        p.hideSpam = Json.bool(o, "hideSpam", true)
        return p
    }
}

extension ApiCodec {
    /// Капсула с сервера: from и to — номера на сервере (свой — это я); текста нет — запечатана и не моя.
    static func capsuleOf(_ o: JSONObject) -> MeetingCapsule? {
        _ = Directory.remember(Json.object(o, "peerInfo"))
        let id = Json.long(o, "id")
        guard id > 0 else { return nil }
        return MeetingCapsule(
            id: id,
            fromId: Directory.local(Json.int(o, "from")),
            toId: Directory.local(Json.int(o, "to")),
            createdAt: Json.date(Json.long(o, "createdAt")) ?? Date(),
            openedAt: Json.date(Json.long(o, "openedAt")),
            text: o["text"] as? String
        )
    }
}
