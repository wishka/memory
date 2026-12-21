import CryptoKit
import Foundation

/// Что изменилось за один проход Net.pump — модели этого хватает, чтобы обновить экран.
struct PumpResult {
    let uploads: [UploadJob]
    /// Отправленные действия и ответ сервера (запись или сообщение с номером сервера).
    let sent: [(op: OutboxOp, answer: JSONObject?)]
    let failed: [OutboxOp]
    let offline: Bool
    /// Сервер не принял вход — нужно войти снова (очередь сохранена).
    var authLost: Bool = false
}

/// Номер, который сервер дал своей записи или истории: вид действия, номер
/// на телефоне, номер сервера, ключ очереди. Хранится в кэше («sent:…»).
struct SentId: Equatable {
    let kind: OpKind
    let localId: Int64
    let serverId: Int64
    let key: String
}

/// Всё сетевое вместе: API, очередь отправки, загрузки, кэш. Одна штука на
/// вошедший аккаунт. Пока сервера нет — поверх DemoServer; с сервером —
/// поверх URLSessionTransport (адрес — API_URL в Secrets.plist). То же — в Net.kt.
final class Net {
    let transport: Transport
    let cache: OfflineCache
    let api: Api
    let tus: TusClient
    let uploads: Uploads
    let outbox: Outbox
    /// Вход на сервер: токены в Связке ключей (SecureStore), без хранилища — в памяти.
    let session: Session
    /// Живой канал: сообщения, «печатает», «прочитано», состав групп.
    let realtime: Realtime
    private let clock: () -> Int64
    private let me: () -> User
    /// Скачанные чужие файлы (фото и видео записей и сообщений): та же папка,
    /// где их ищет MediaFiles.resolve («netmedia/…»).
    var mediaDir: URL { MediaFiles.netDirectory }

    /// tokens — где хранить токены входа (SecureStore); nil — только в памяти.
    /// realtime — живой канал; nil — демо (события от демо-сервера).
    /// tempDir — куда класть зашифрованные копии файлов секретных переписок.
    init(
        transport: Transport,
        cache: OfflineCache,
        clock: @escaping () -> Int64,
        me: @escaping () -> User,
        tokens: KeyValueStore? = nil,
        login: String = "",
        prepare: @escaping (UploadJob) async -> UploadJob = { $0 },
        source: @escaping (String) -> ByteSource? = { UploadFiles.source($0) },
        chunkSize: Int = TusClient.defaultChunk,
        realtime: Realtime? = nil,
        tempDir: URL = FileManager.default.temporaryDirectory
    ) {
        self.transport = transport
        self.cache = cache
        self.clock = clock
        self.me = me
        let session = Session(store: tokens, login: login)
        let api = Api(transport: transport, me: me, session: session)
        let tus = TusClient(api: api, chunkSize: chunkSize)
        self.session = session
        self.api = api
        self.tus = tus
        let encrypting: (UploadJob) async -> UploadJob = { job in
            let prepared = await prepare(job)
            return Net.encryptIfSecret(prepared, tempDir: tempDir)
        }
        self.uploads = Uploads(cache: cache, tus: tus, clock: clock, prepare: encrypting, source: source)
        self.outbox = Outbox(cache: cache, clock: clock)
        if let realtime {
            self.realtime = realtime
        } else {
            let demoChannel = DemoRealtime(clock: clock)
            (transport as? DemoServer)?.realtime = demoChannel
            self.realtime = demoChannel
        }
    }

    /// Демо: встроенный сервер и кэш в памяти — для тестов и пока нет аккаунта.
    static func demo(
        clock: @escaping () -> Int64,
        me: @escaping () -> User,
        cache: OfflineCache = MemoryCache(),
        chunkSize: Int = TusClient.defaultChunk,
        tokens: KeyValueStore? = nil,
        login: String = "demo"
    ) -> Net {
        let server = DemoServer(me: me, clock: clock)
        return Net(transport: server, cache: cache, clock: clock, me: me, tokens: tokens, login: login, chunkSize: chunkSize)
    }

    /// Секретная переписка: файл шифруется на телефоне (FileCrypto, MEMF1)
    /// после сжатия — сервер хранит только шифротекст.
    static func encryptIfSecret(_ job: UploadJob, tempDir: URL) -> UploadJob {
        if job.secretKey.isEmpty { return job }
        guard let key = FileKey.decode(job.secretKey) else { return job }
        let srcPath: String = job.uploadPath.isEmpty ? job.path : job.uploadPath
        let src = UploadFiles.url(srcPath)
        guard FileManager.default.fileExists(atPath: src.path) else { return job }
        let dst = tempDir.appendingPathComponent("\(job.id).memf")
        do {
            try FileCrypto.encryptFile(src, dst, key)
        } catch {
            // Не зашифровалось — открытым не отправляем: загрузка не найдёт файл и не уйдёт
            var broken = job
            broken.uploadPath = dst.path + ".missing"
            return broken
        }
        // Сжатая копия больше не нужна — уходит зашифрованная
        if !job.uploadPath.isEmpty && job.uploadPath != job.path {
            try? FileManager.default.removeItem(at: UploadFiles.url(job.uploadPath))
        }
        var out = job
        out.uploadPath = dst.path
        let attrs = try? FileManager.default.attributesOfItem(atPath: dst.path)
        out.size = (attrs?[.size] as? NSNumber)?.int64Value ?? 0
        return out
    }

    /// Встроенный демо-сервер, если работаем с ним (для «Данные и сеть»).
    var demo: DemoServer? { transport as? DemoServer }

    // MARK: - Файлы с сервера

    /// Файл лежит на сервере (а не на этом телефоне).
    func isRemote(_ path: String) -> Bool { path.contains("/v1/uploads/") }

    /// Где на телефоне будет копия файла с сервера.
    func mediaFile(_ path: String, ext: String = "") -> URL {
        let digest = SHA256.hash(data: Data(path.utf8))
        let hex: String = digest.map { String(format: "%02x", $0) }.joined()
        let clean: String = String(ext.filter { $0.isLetter || $0.isNumber || $0 == "." }.prefix(6))
        let name: String = String(hex.prefix(32)) + clean
        return mediaDir.appendingPathComponent(name)
    }

    /// Скачанная копия в состоянии: «netmedia/<имя>», без полного пути (MediaFiles.resolve).
    func mediaRef(_ file: URL) -> String { MediaFiles.netPrefix + file.lastPathComponent }

    /// Скачать файл с сервера (уже скачанный — сразу). key — файл секретной
    /// переписки: на сервере шифротекст, расшифровывается здесь.
    @discardableResult
    func fetchMedia(_ path: String, key: FileKey? = nil, ext: String = "") async throws -> URL {
        let f = mediaFile(path, ext: ext)
        let fm = FileManager.default
        let attrs = try? fm.attributesOfItem(atPath: f.path)
        let size: Int64 = (attrs?[.size] as? NSNumber)?.int64Value ?? 0
        if size > 0 { return f }
        let bytes = try await api.download(path)
        let plain: Data
        if let key {
            plain = try FileCrypto.decrypt(bytes, key)
        } else {
            plain = bytes
        }
        try? fm.createDirectory(at: mediaDir, withIntermediateDirectories: true)
        // Целиком во временный файл и замена: оборванная запись не оставит половину
        try plain.write(to: f, options: .atomic)
        // Своё сообщество с этим фото уйдёт на сервер со ссылкой, без повторной загрузки
        if key == nil { rememberRemote(mediaRef(f), path) }
        return f
    }

    /// Приставка ключей кэша: файл на телефоне → его адрес на сервере.
    static let remotePrefix = "remote:"

    /// Файл на телефоне — копия файла на сервере (скачан или отправлен): его адрес там.
    func remoteFor(_ local: String) -> String? {
        if isRemote(local) { return local }
        return cache.get(Self.remotePrefix + local)?.value
    }

    private func rememberRemote(_ local: String, _ remote: String) {
        if local.isEmpty || isRemote(local) { return }
        cache.put(Self.remotePrefix + local, remote, at: clock())
    }

    private func codec() -> ApiCodec { ApiCodec(me: me()) }

    func newKey() -> String { UUID().uuidString.lowercased() }

    /// Лента страницами: старое — с сервера и из кэша.
    func feedPager() -> Pager<Post> {
        let c = codec()
        let api = self.api
        return Pager<Post>(
            cacheKey: CacheKeys.feed,
            cache: cache,
            idOf: { $0.id },
            encode: { c.postJson($0) },
            decode: { c.postOf($0) },
            clock: clock,
            load: { cursor in try await api.feed(cursor) }
        )
    }

    /// «Интересное» страницами — как лента, со своим кэшем.
    func explorePager() -> Pager<Post> {
        let c = codec()
        let api = self.api
        return Pager<Post>(
            cacheKey: CacheKeys.explore,
            cache: cache,
            idOf: { $0.id },
            encode: { c.postJson($0) },
            decode: { c.postOf($0) },
            clock: clock,
            load: { cursor in try await api.explore(cursor) }
        )
    }

    // MARK: - Постановка в очередь

    /// Фото и видео записи/сообщения — в загрузки (стикеры и гифки — как есть, они маленькие).
    /// secretKeys — ключи файлов секретной переписки (attachmentId → FileKey.encoded):
    /// такие уходят любые (и документы, и голосовые) и только зашифрованными.
    private func queueMedia(_ owner: String, _ media: [Attachment], secretKeys: [String: String] = [:]) {
        for a in media {
            let secretKey: String = secretKeys[a.id] ?? ""
            let secret = !secretKey.isEmpty
            let visual = (a.kind == .photo || a.kind == .video) && !a.sticker
            if !(secret || visual) { continue }
            if a.fileName.isEmpty || a.fileName.hasPrefix("/v1/") { continue }
            var job = UploadJob(id: newKey(), attachmentId: a.id, owner: owner, path: a.fileName, video: a.kind == .video)
            job.secretKey = secretKey
            uploads.add(job)
        }
    }

    /// Новая история: файл — в загрузки, история — в очередь (уйдёт после него).
    @discardableResult
    func queueStory(_ story: Story) -> String {
        let key = newKey()
        let media: [Attachment] = story.media.map { [$0] } ?? []
        queueMedia(key, media)
        let payload = Json.string(codec().storyJson(story))
        outbox.enqueue(OutboxOp(key: key, kind: .createStory, target: story.id, payload: payload))
        return key
    }

    /// Запись в сообществе — как своя запись, но в его ленту.
    @discardableResult
    func queueGroupPost(_ communityId: Int, _ post: Post) -> String {
        let key = post.outboxKey.isEmpty ? newKey() : post.outboxKey
        queueMedia(key, post.media)
        var clean = post
        clean.outboxKey = ""
        var payload: JSONObject = [:]
        payload["community"] = communityId
        payload["post"] = codec().postJson(clean)
        outbox.enqueue(OutboxOp(key: key, kind: .createGroupPost, target: post.id, payload: Json.string(payload)))
        return key
    }

    /// Комментарий с фото, видео или гифкой: файлы — в загрузки, комментарий — следом.
    @discardableResult
    func queueComment(_ postId: Int64, _ comment: Comment) -> String {
        let key = newKey()
        queueMedia(key, comment.media)
        var payload: JSONObject = [:]
        payload["post"] = postId
        payload["comment"] = codec().commentJson(comment)
        outbox.enqueue(OutboxOp(key: key, kind: .createComment, target: comment.id, payload: Json.string(payload)))
        return key
    }

    /// Свой PRISM: видео и обложка — в загрузки, ролик — в очередь.
    @discardableResult
    func queuePrism(_ prism: Prism) -> String {
        let key = newKey()
        let files: [Attachment] = [prism.video, prism.cover].compactMap { $0 }
        queueMedia(key, files)
        let payload = Json.string(codec().prismJson(prism))
        outbox.enqueue(OutboxOp(key: key, kind: .createPrism, target: prism.id, payload: payload))
        return key
    }

    /// Фото сообщества: заставка и фото товаров.
    private func communityMedia(_ g: MemoryGroup) -> [Attachment] {
        let cover: [Attachment] = g.cover.map { [$0] } ?? []
        let photos: [Attachment] = g.shop.flatMap { $0.photos }
        return cover + photos
    }

    /// Своё сообщество — на сервер целиком. Фото, которые уже там (скачаны
    /// оттуда или отправлены раньше), второй раз не загружаются.
    @discardableResult
    func queueCommunity(_ g: MemoryGroup) -> String {
        let key = newKey()
        let fresh: [Attachment] = communityMedia(g).filter { remoteFor($0.fileName) == nil }
        queueMedia(key, fresh)
        var clean = g
        clean.posts = []
        let payload = Json.string(codec().groupJson(clean))
        outbox.enqueue(OutboxOp(key: key, kind: .saveCommunity, target: Int64(g.id), payload: payload))
        return key
    }

    /// Новая запись: вложения — в загрузки, сама запись — в очередь (уйдёт после них).
    @discardableResult
    func queuePost(_ post: Post) -> String {
        let key = post.outboxKey.isEmpty ? newKey() : post.outboxKey
        queueMedia(key, post.media)
        var clean = post
        clean.outboxKey = ""
        let payload = Json.string(codec().postJson(clean))
        outbox.enqueue(OutboxOp(key: key, kind: .createPost, target: post.id, payload: payload))
        return key
    }

    func queueLike(_ postId: Int64, liked: Bool) {
        outbox.enqueue(OutboxOp(key: newKey(), kind: liked ? .like : .unlike, target: postId))
    }

    /// Сообщение в очередь. secretKeys — ключи файлов секретной переписки
    /// (attachmentId → FileKey.encoded): такие вложения шифруются перед загрузкой.
    @discardableResult
    func queueMessage(_ chatId: Int, _ message: Message, secretKeys: [String: String] = [:]) -> String {
        let key = newKey()
        queueMedia(key, message.attachments, secretKeys: secretKeys)
        var clean = message
        clean.pending = false
        let payload = Json.string(codec().messageJson(clean))
        outbox.enqueue(OutboxOp(key: key, kind: .sendMessage, target: Int64(chatId), payload: payload))
        return key
    }

    /// Любой запрос — в очередь: группы, «прочитано», профиль. coalesce —
    /// «важно только последнее» (например, "me" — профиль): прежний такой же снимается.
    @discardableResult
    func queueCall(_ method: String, _ path: String, body: JSONObject? = nil, coalesce: String? = nil) -> String {
        let key = newKey()
        var payload: JSONObject = [:]
        payload["method"] = method
        payload["path"] = path
        payload["body"] = body.map { $0 as Any } ?? NSNull()
        payload["coalesce"] = coalesce ?? ""
        outbox.enqueue(OutboxOp(key: key, kind: .call, target: 0, payload: Json.string(payload)))
        return key
    }

    /// Войти на сервер с этого телефона.
    func signIn(login: String, password: String, device: String, platform: String, code: String? = nil) async throws {
        try await api.signIn(login: login, password: password, device: device, platform: platform, code: code)
    }

    /// Снова вошли: что ждало из-за закрытого входа — пробовать сразу.
    func retryAuth() {
        let auth = NetError.Kind.auth.rawValue
        for op in outbox.all() where op.error == auth {
            outbox.retryNow(op.key)
        }
        for job in uploads.all() where job.state == .waiting && job.error == auth {
            var j = job
            j.nextAt = 0
            j.attempts = 0
            uploads.save(j)
        }
    }

    /// Своё сообщество — PATCH. Путь фото на сервере: только что загружено,
    /// уже было там — или фото не отправляем.
    private func saveCommunity(_ g: MemoryGroup, _ op: OutboxOp, _ remote: [String: String]) async throws -> JSONObject {
        func fix(_ a: Attachment) -> Attachment? {
            guard let url = remote[a.id] ?? remoteFor(a.fileName) else { return nil }
            var x = a
            x.fileName = url
            return x
        }
        var sent = g
        sent.cover = g.cover.flatMap { fix($0) }
        sent.shop = g.shop.map { pr -> Product in
            var x = pr
            x.photos = pr.photos.compactMap { fix($0) }
            return x
        }
        let answer = try await api.send("PATCH", "/v1/communities/\(op.target)", body: api.communityBody(sent), key: op.key)
        // Свои файлы теперь и на сервере — запомнить их адреса
        var byId: [String: Attachment] = [:]
        for a in communityMedia(g) { byId[a.id] = a }
        for a in communityMedia(sent) {
            if let local = byId[a.id] { rememberRemote(local.fileName, a.fileName) }
        }
        return answer
    }

    /// Вложения с путями на сервере вместо путей на телефоне.
    private func withRemote(_ media: [Attachment], _ remote: [String: String]) -> [Attachment] {
        media.map { a in
            guard let url = remote[a.id] else { return a }
            var x = a
            x.fileName = url
            return x
        }
    }

    private func send(_ op: OutboxOp) async throws -> JSONObject? {
        let c = codec()
        let remote = uploads.doneFor(op.key) ?? [:]
        switch op.kind {
        case .createPost:
            guard let o = Json.parse(op.payload), var post = c.postOf(o) else { throw NetError(.badData, message: "payload") }
            post.media = withRemote(post.media, remote)
            let saved = try await api.createPost(post, key: op.key)
            return c.postJson(saved)
        case .like, .unlike:
            try await api.like(op.target, liked: op.kind == .like, key: op.key)
            return nil
        case .sendMessage:
            guard let o = Json.parse(op.payload), var m = c.messageOf(o) else { throw NetError(.badData, message: "payload") }
            m.attachments = withRemote(m.attachments, remote)
            var body = c.messageJson(m)
            if op.target == Int64(personalChatId) {
                // «Личное»: сервер сам знает, какая это переписка; device — чтобы этот телефон
                // не получил своё же сообщение второй раз по живому каналу
                body["device"] = session.deviceId ?? ""
                return try await api.send("POST", "/v1/chats/self/messages", body: body, key: op.key)
            }
            // Ответ сервера как есть: с номером и sentAt
            return try await api.sendRaw(Int(op.target), body, key: op.key)
        case .createStory:
            guard let o = Json.parse(op.payload) else { throw NetError(.badData, message: "payload") }
            let story = c.storyOf(o)
            var body: JSONObject = [:]
            body["text"] = story.text
            body["bg"] = story.bg
            body["seed"] = story.seed
            body["close"] = story.closeFriends
            if let file = story.media {
                let sent: Attachment = withRemote([file], remote)[0]
                body["media"] = c.attachmentJson(sent)
            }
            return try await api.send("POST", "/v1/stories", body: body, key: op.key)
        case .createGroupPost:
            guard let p = Json.parse(op.payload), let po = Json.object(p, "post"), var post = c.postOf(po) else {
                throw NetError(.badData, message: "payload")
            }
            post.media = withRemote(post.media, remote)
            let community = Json.int(p, "community")
            return try await api.send("POST", "/v1/communities/\(community)/posts", body: c.postJson(post), key: op.key)
        case .createPrism:
            guard let o = Json.parse(op.payload), let prism = c.prismOf(o) else { throw NetError(.badData, message: "payload") }
            var body: JSONObject = [:]
            body["caption"] = prism.caption
            body["music"] = prism.music
            body["seed"] = prism.seed
            body["durationMs"] = Int64(prism.durationMs)
            if let v = prism.video { body["video"] = c.attachmentJson(withRemote([v], remote)[0]) }
            if let cv = prism.cover { body["cover"] = c.attachmentJson(withRemote([cv], remote)[0]) }
            return try await api.send("POST", "/v1/prisms", body: body, key: op.key)
        case .createComment:
            guard let p = Json.parse(op.payload), let co = Json.object(p, "comment"), var comment = c.commentOf(co) else {
                throw NetError(.badData, message: "payload")
            }
            comment.media = withRemote(comment.media, remote)
            return try await api.send("POST", "/v1/posts/\(Json.long(p, "post"))/comments", body: api.commentBody(comment), key: op.key)
        case .saveCommunity:
            guard let o = Json.parse(op.payload), let g = c.groupOf(o) else { throw NetError(.badData, message: "payload") }
            return try await saveCommunity(g, op, remote)
        case .call:
            guard let p = Json.parse(op.payload) else { throw NetError(.badData, message: "payload") }
            let method = Json.string(p, "method")
            let path = Json.string(p, "path")
            return try await api.send(method, path, body: Json.object(p, "body"), key: op.key)
        }
    }

    /// Один проход: догрузить, что можно (не больше maxUploads файлов за раз),
    /// потом отправить готовое из очереди. Нет сети — вернётся offline.
    func pump(maxUploads: Int = 3, onProgress: (UploadJob) -> Void = { _ in }) async -> PumpResult {
        var order: [String] = []
        var touched: [String: UploadJob] = [:]
        var offline = false
        var authLost = false
        for _ in 0..<maxUploads {
            let step = await uploads.runOnce { job in
                if touched[job.id] == nil { order.append(job.id) }
                touched[job.id] = job
                onProgress(job)
            }
            guard let j = step else { break }
            if touched[j.id] == nil { order.append(j.id) }
            touched[j.id] = j
            if j.state == .waiting && j.error == NetError.Kind.offline.rawValue {
                offline = true
                break
            }
            if j.state == .waiting && j.error == NetError.Kind.auth.rawValue {
                authLost = true
                break
            }
        }
        var sent: [(op: OutboxOp, answer: JSONObject?)] = []
        var failed: [OutboxOp] = []
        if !offline {
            let uploads = self.uploads
            let r = await outbox.flush(
                ready: { op in
                    let simple = op.kind == .like || op.kind == .unlike || op.kind == .call
                    return simple || uploads.doneFor(op.key) != nil
                },
                failedDeps: { op in uploads.failedFor(op.key) },
                send: { op in try await self.send(op) },
                onSent: { op, answer in
                    sent.append((op: op, answer: answer))
                    uploads.clearOwner(op.key)
                    self.rememberServerId(op, answer)
                },
                onFailed: { op, _ in failed.append(op) }
            )
            offline = r.offline
            authLost = authLost || r.authLost
        }
        let jobs: [UploadJob] = order.compactMap { touched[$0] }
        return PumpResult(uploads: jobs, sent: sent, failed: failed, offline: offline, authLost: authLost)
    }

    /// Приставка ключей кэша с номерами сервера отправленных записей и историй.
    static let sentPrefix = "sent:"

    /// Номер, который сервер дал записи или истории, — запоминается в кэше:
    /// отправка могла пройти в фоне (BackgroundNet), без экрана, и приложение
    /// подхватит номер при следующем открытии (takeServerIds).
    private func rememberServerId(_ op: OutboxOp, _ answer: JSONObject?) {
        // «Личное»: номер — время сервера (по нему удаляют); local — номер сообщения на телефоне
        if op.kind == .sendMessage && op.target == Int64(personalChatId) {
            rememberPersonalSent(op, answer)
            return
        }
        let kinds: [OpKind] = [.createPost, .createStory, .createGroupPost, .createPrism, .createComment]
        if !kinds.contains(op.kind) { return }
        guard let answer else { return }
        let id = Json.long(answer, "id")
        if id <= 0 { return }
        var o: JSONObject = [:]
        o["kind"] = op.kind.rawValue
        o["local"] = op.target
        o["server"] = id
        o["key"] = op.key
        cache.put(Self.sentPrefix + op.key, Json.string(o), at: clock())
    }

    private func rememberPersonalSent(_ op: OutboxOp, _ answer: JSONObject?) {
        guard let answer else { return }
        let sentAt = Json.long(answer, "sentAt")
        let local: Int64 = Json.parse(op.payload).map { Json.long($0, "id") } ?? 0
        if sentAt <= 0 || local == 0 { return }
        var o: JSONObject = [:]
        o["kind"] = op.kind.rawValue
        o["local"] = local
        o["server"] = sentAt
        o["key"] = op.key
        cache.put(Self.sentPrefix + op.key, Json.string(o), at: clock())
    }

    /// Ключи очереди сообщений «Личного»: все или одного сообщения (по его номеру на телефоне).
    func queuedPersonal(_ messageId: Int64? = nil) -> [String] {
        let target = Int64(personalChatId)
        let ops: [OutboxOp] = outbox.all().filter { op in
            guard op.kind == .sendMessage, op.target == target else { return false }
            guard let messageId else { return true }
            let id: Int64 = Json.parse(op.payload).map { Json.long($0, "id") } ?? 0
            return id == messageId
        }
        return ops.map(\.key)
    }

    /// Отправленные записи и истории (номер на телефоне → номер сервера). Забираются один раз.
    func takeServerIds() -> [SentId] {
        var out: [SentId] = []
        for k in cache.keys(Self.sentPrefix) {
            let entry = cache.get(k)
            cache.remove(k)
            guard let text = entry?.value, let o = Json.parse(text) else { continue }
            guard let kind = OpKind.of(Json.string(o, "kind")) else { continue }
            let item = SentId(kind: kind, localId: Json.long(o, "local"), serverId: Json.long(o, "server"), key: Json.string(o, "key"))
            out.append(item)
        }
        // Удалили на телефоне, пока оно уходило: дошло — удалить и на сервере
        var kept: [SentId] = []
        for item in out {
            let dropKey = Self.dropPrefix + item.key
            let messageKey = Self.dropMessagePrefix + String(item.localId)
            let byKey = cache.get(dropKey) != nil
            let byMessage = item.kind == .sendMessage && cache.get(messageKey) != nil
            if !byKey && !byMessage {
                kept.append(item)
                continue
            }
            cache.remove(dropKey)
            if item.kind == .sendMessage { cache.remove(messageKey) }
            let path: String
            switch item.kind {
            case .createStory: path = "/v1/stories/\(item.serverId)"
            case .sendMessage: path = "/v1/chats/self/messages/\(item.serverId)"
            case .createComment: path = "/v1/comments/\(item.serverId)"
            default: path = "/v1/posts/\(item.serverId)"
            }
            queueCall("DELETE", path)
        }
        return kept
    }

    /// Приставка ключей кэша: удалили на телефоне то, что ещё уходило.
    static let dropPrefix = "drop:"

    /// Приставка ключей кэша: сообщение «Личного» удалили, пока оно уходило (по его номеру на телефоне).
    static let dropMessagePrefix = "dropmsg:"

    /// Сообщение «Личного» удалили, а в очереди его уже нет (уходит прямо сейчас):
    /// когда придёт время сервера — удалить и там.
    func dropPersonalMessage(_ messageId: Int64) {
        cache.put(Self.dropMessagePrefix + String(messageId), "1", at: clock())
    }

    /// Удалили то, что ещё не ушло (запись, PRISM): ждёт в очереди — снять
    /// вместе с загрузками; уже уходит — удалить на сервере, когда придёт номер.
    func discard(_ key: String) {
        if key.isEmpty { return }
        // Метка — всегда: действие могло уже уходить прямо сейчас
        cache.put(Self.dropPrefix + key, "1", at: clock())
        if outbox.get(key) == nil { return }
        outbox.remove(key)
        for job in uploads.all() where job.owner == key {
            uploads.remove(job.id)
        }
    }

    /// Правка ещё не ушедшей записи: в очереди — уже новый текст и вложения.
    func updateQueuedPost(_ key: String, _ post: Post) {
        guard let op = outbox.get(key) else { return }
        var clean = post
        clean.outboxKey = ""
        let json = codec().postJson(clean)
        switch op.kind {
        case .createPost:
            outbox.replacePayload(key, Json.string(json))
        case .createGroupPost:
            var o: JSONObject = Json.parse(op.payload) ?? [:]
            o["post"] = json
            outbox.replacePayload(key, Json.string(o))
        default:
            return
        }
        // Убранные правкой вложения — не загружать: их файлов уже нет, иначе не ушла бы вся запись
        let keep = Set(post.media.map(\.id))
        for job in uploads.all() where job.owner == key && !keep.contains(job.attachmentId) {
            uploads.remove(job.id)
        }
    }

    /// Сеть вернулась: что ждало из-за «нет сети», пробуем сразу, без
    /// накопленной паузы (паузы после ошибок сервера — остаются).
    func wake() {
        let offline = NetError.Kind.offline.rawValue
        for op in outbox.all() where op.error == offline && op.nextAt > 0 {
            outbox.retryNow(op.key)
        }
        for job in uploads.all() where job.state == .waiting && job.error == offline {
            var j = job
            j.nextAt = 0
            j.attempts = 0
            uploads.save(j)
        }
    }

    /// Есть ли что делать: загрузки или очередь.
    var busy: Bool {
        if outbox.count > 0 { return true }
        return uploads.all().contains { $0.state == .waiting || $0.state == .uploading }
    }

    /// Ближайший момент, когда есть смысл пробовать снова (мс); 0 — сейчас.
    func nextAttemptAt() -> Int64 {
        var times: [Int64] = outbox.all().map { $0.nextAt }
        for job in uploads.all() where job.state == .waiting { times.append(job.nextAt) }
        return times.min() ?? 0
    }
}

/// Пинок фоновой отправке: что-то добавили в очередь или появилась сеть.
/// Пинки схлопываются (как Channel.CONFLATED на Android): пока никто не
/// ждёт, запоминается один. wait — до пинка или до таймаута.
final class NetKicker {
    private let lock = NSLock()
    private var pending = false
    private var waiter: CheckedContinuation<Void, Never>?
    private var generation = 0

    func kick() {
        lock.lock()
        if let w = waiter {
            waiter = nil
            lock.unlock()
            w.resume()
        } else {
            pending = true
            lock.unlock()
        }
    }

    func wait(timeoutMs: Int64) async {
        await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in
            begin(c, timeoutMs: timeoutMs)
        }
    }

    private func begin(_ c: CheckedContinuation<Void, Never>, timeoutMs: Int64) {
        lock.lock()
        if pending {
            pending = false
            lock.unlock()
            c.resume()
            return
        }
        // Прежний ждущий (не должно быть) — отпустить, чтобы не завис
        let previous = waiter
        generation += 1
        let gen = generation
        waiter = c
        lock.unlock()
        previous?.resume()
        let nanos = UInt64(max(timeoutMs, 0)) * 1_000_000
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: nanos)
            self?.timeout(gen)
        }
    }

    private func timeout(_ gen: Int) {
        lock.lock()
        guard gen == generation, let w = waiter else {
            lock.unlock()
            return
        }
        waiter = nil
        lock.unlock()
        w.resume()
    }
}
