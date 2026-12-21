package ru.wishka.memory.data.net

import org.json.JSONObject
import ru.wishka.memory.data.Attachment
import ru.wishka.memory.data.MediaKind
import ru.wishka.memory.data.Message
import ru.wishka.memory.data.Post
import ru.wishka.memory.data.StateStore
import ru.wishka.memory.data.User
import ru.wishka.memory.data.FileCrypto
import ru.wishka.memory.data.FileKey
import ru.wishka.memory.data.auth.KeyValueStore
import java.io.File
import java.util.UUID

/** Отправленная запись или история и номер, который ей дал сервер. */
data class SentId(val kind: OpKind, val localId: Long, val serverId: Long, val key: String)

/** Что изменилось за один проход Net.pump — модели этого хватает, чтобы обновить экран. */
data class PumpResult(
    val uploads: List<UploadJob>,
    /** Отправленные действия и ответ сервера (запись или сообщение с номером сервера). */
    val sent: List<Pair<OutboxOp, JSONObject?>>,
    val failed: List<OutboxOp>,
    val offline: Boolean,
    /** Сервер не принял вход — нужно войти снова (очередь сохранена). */
    val authLost: Boolean = false,
)

/**
 * Всё сетевое вместе: API, очередь отправки, загрузки, кэш. Одна штука на
 * вошедший аккаунт. Пока сервера нет — поверх DemoServer; с сервером —
 * поверх OkHttpTransport (адрес — API_URL в сборке).
 */
class Net(
    val transport: Transport,
    val cache: OfflineCache,
    private val clock: () -> Long,
    private val me: () -> User,
    /** Где хранить токены входа (SecurePrefs); null — без входа. */
    tokens: KeyValueStore? = null,
    login: String = "",
    prepare: suspend (UploadJob) -> UploadJob = { it },
    source: (String) -> ByteSource? = { p -> java.io.File(p).takeIf { it.exists() }?.let(::FileSource) },
    chunkSize: Int = TusClient.DEFAULT_CHUNK,
    /** Живой канал; null — демо (события от демо-сервера). */
    realtime: Realtime? = null,
    /** Куда класть зашифрованные копии файлов секретных переписок. */
    private val tempDir: File = File(System.getProperty("java.io.tmpdir") ?: "."),
) {
    val session = Session(tokens, login)
    val api = Api(transport, me, session)
    val tus = TusClient(api, chunkSize)
    val uploads = Uploads(cache, tus, clock, { job -> encryptIfSecret(prepare(job)) }, source)
    val outbox = Outbox(cache, clock)
    val realtime: Realtime = realtime ?: DemoRealtime(clock).also { rt -> (transport as? DemoServer)?.realtime = rt }

    /**
     * Секретная переписка: файл шифруется на телефоне (FileCrypto, MEMF1)
     * после сжатия — сервер хранит только шифротекст.
     */
    private fun encryptIfSecret(job: UploadJob): UploadJob {
        if (job.secretKey.isEmpty()) return job
        val key = FileKey.decode(job.secretKey) ?: return job
        val src = File(job.uploadPath.ifEmpty { job.path })
        if (!src.exists()) return job
        val dst = File(tempDir.apply { mkdirs() }, "${job.id}.memf")
        FileCrypto.encryptFile(src, dst, key)
        // Сжатая копия больше не нужна — уходит зашифрованная
        if (job.uploadPath.isNotEmpty() && job.uploadPath != job.path) File(job.uploadPath).delete()
        return job.copy(uploadPath = dst.path, size = dst.length())
    }

    /** Скачанные чужие файлы (фото и видео записей и сообщений). */
    private val mediaDir = File(tempDir.parentFile ?: tempDir, "media")

    /** Файл лежит на сервере (а не на этом телефоне). */
    fun isRemote(path: String): Boolean = path.contains("/v1/uploads/")

    /** Где на телефоне будет копия файла с сервера. */
    fun mediaFile(path: String, ext: String = ""): File {
        val hash = java.security.MessageDigest.getInstance("SHA-256").digest(path.toByteArray()).joinToString("") { "%02x".format(it) }
        return File(mediaDir, hash.take(32) + ext.filter { it.isLetterOrDigit() || it == '.' }.take(6))
    }

    /**
     * Скачать файл с сервера (уже скачанный — сразу). key — файл секретной
     * переписки: на сервере шифротекст, расшифровывается здесь.
     */
    suspend fun fetchMedia(path: String, key: FileKey? = null, ext: String = ""): File {
        val f = mediaFile(path, ext)
        if (f.exists() && f.length() > 0) return f
        val bytes = api.download(path)
        val plain = if (key != null) FileCrypto.decrypt(bytes, key) else bytes
        mediaDir.mkdirs()
        val part = File(mediaDir, f.name + ".part")
        part.writeBytes(plain)
        if (!part.renameTo(f)) { f.writeBytes(plain); part.delete() }
        // Своё сообщество с этим фото уйдёт на сервер со ссылкой, без повторной загрузки
        if (key == null) rememberRemote(f.path, path)
        return f
    }

    /** Встроенный демо-сервер, если работаем с ним (для «Данные и сеть»). */
    val demo: DemoServer? get() = transport as? DemoServer

    private fun codec() = StateStore.Codec(me())

    fun newKey(): String = UUID.randomUUID().toString()

    /** Лента страницами: старое — с сервера и из кэша. */
    fun feedPager(): Pager<Post> {
        val c = codec()
        return Pager(CacheKeys.FEED, cache, { it.id }, { c.postJson(it) }, { runCatching { c.postOf(it) }.getOrNull() }, clock) { cursor ->
            api.feed(cursor)
        }
    }

    // ── Постановка в очередь ─────────────────────────────────────────

    /** Фото и видео записи/сообщения — в загрузки (стикеры и гифки — как есть, они маленькие). */
    private fun queueMedia(owner: String, media: List<Attachment>, secretKeys: Map<String, String> = emptyMap()) {
        media.filter { a ->
            val secret = a.id in secretKeys
            // Секретное — любые файлы (и документы, и голосовые): открытым на сервер не уходит ничего
            (secret || ((a.kind == MediaKind.Photo || a.kind == MediaKind.Video) && !a.sticker)) && a.path.isNotEmpty() && !a.path.startsWith("/v1/")
        }.forEach { a ->
            uploads.add(UploadJob(newKey(), a.id, owner, a.path, video = a.kind == MediaKind.Video, secretKey = secretKeys[a.id].orEmpty()))
        }
    }

    /** «Интересное» страницами — как лента, со своим кэшем. */
    fun explorePager(): Pager<Post> {
        val c = codec()
        return Pager(CacheKeys.EXPLORE, cache, { it.id }, { c.postJson(it) }, { runCatching { c.postOf(it) }.getOrNull() }, clock) { cursor ->
            api.explore(cursor)
        }
    }

    /** Новая история: файл — в загрузки, история — в очередь (уйдёт после него). */
    fun queueStory(story: ru.wishka.memory.data.Story): String {
        val key = newKey()
        queueMedia(key, listOfNotNull(story.media))
        outbox.enqueue(OutboxOp(key, OpKind.CreateStory, story.id, codec().storyJson(story).toString()))
        return key
    }

    /** Запись в сообществе — как своя запись, но в его ленту. */
    fun queueGroupPost(communityId: Int, post: Post): String {
        val key = post.outboxKey.ifEmpty { newKey() }
        queueMedia(key, post.media)
        val payload = JSONObject().put("community", communityId).put("post", codec().postJson(post.copy(outboxKey = "")))
        outbox.enqueue(OutboxOp(key, OpKind.CreateGroupPost, post.id, payload.toString()))
        return key
    }

    /** Свой PRISM: видео и обложка — в загрузки, ролик — в очередь. */
    fun queuePrism(prism: ru.wishka.memory.data.Prism): String {
        val key = newKey()
        queueMedia(key, listOfNotNull(prism.video, prism.cover))
        outbox.enqueue(OutboxOp(key, OpKind.CreatePrism, prism.id, codec().prismJson(prism).toString()))
        return key
    }

    /** Фото сообщества: заставка и фото товаров. */
    private fun communityMedia(g: ru.wishka.memory.data.Group): List<Attachment> =
        listOfNotNull(g.cover) + g.shop.flatMap { it.photos }

    /**
     * Своё сообщество — на сервер целиком. Фото, которые уже там (скачаны
     * оттуда или отправлены раньше), второй раз не загружаются.
     */
    fun queueCommunity(g: ru.wishka.memory.data.Group): String {
        val key = newKey()
        queueMedia(key, communityMedia(g).filter { remoteFor(it.path) == null })
        outbox.enqueue(OutboxOp(key, OpKind.SaveCommunity, g.id.toLong(), codec().groupJson(g.copy(posts = emptyList())).toString()))
        return key
    }

    /** Файл на телефоне — копия файла на сервере (скачан или отправлен): его адрес там. */
    fun remoteFor(local: String): String? =
        if (isRemote(local)) local else runCatching { cache.get(REMOTE + local)?.value }.getOrNull()

    private fun rememberRemote(local: String, remote: String) {
        if (local.isNotEmpty() && !isRemote(local)) runCatching { cache.put(REMOTE + local, remote, clock()) }
    }

    /** Новая запись: вложения — в загрузки, сама запись — в очередь (уйдёт после них). */
    fun queuePost(post: Post): String {
        val key = post.outboxKey.ifEmpty { newKey() }
        queueMedia(key, post.media)
        outbox.enqueue(OutboxOp(key, OpKind.CreatePost, post.id, codec().postJson(post.copy(outboxKey = "")).toString()))
        return key
    }

    /** Комментарий с фото, видео или гифкой: файлы — в загрузки, комментарий — следом. */
    fun queueComment(postId: Long, comment: ru.wishka.memory.data.Comment): String {
        val key = newKey()
        queueMedia(key, comment.media)
        val payload = JSONObject().put("post", postId).put("comment", codec().commentJson(comment))
        outbox.enqueue(OutboxOp(key, OpKind.CreateComment, comment.id, payload.toString()))
        return key
    }

    fun queueLike(postId: Long, liked: Boolean) {
        outbox.enqueue(OutboxOp(newKey(), if (liked) OpKind.Like else OpKind.Unlike, postId))
    }

    /**
     * Сообщение в очередь. secretKeys — ключи файлов секретной переписки
     * (attachmentId → FileKey.encoded): такие вложения шифруются перед загрузкой.
     */
    fun queueMessage(chatId: Int, message: Message, secretKeys: Map<String, String> = emptyMap()): String {
        val key = newKey()
        queueMedia(key, message.attachments, secretKeys)
        outbox.enqueue(OutboxOp(key, OpKind.SendMessage, chatId.toLong(), codec().messageJson(message.copy(pending = false)).toString()))
        return key
    }

    /**
     * Любой запрос — в очередь: группы, «прочитано», профиль. coalesce —
     * «важно только последнее» (например, "me" — профиль): прежний такой же снимается.
     */
    fun queueCall(method: String, path: String, body: JSONObject? = null, coalesce: String? = null): String {
        val key = newKey()
        val payload = JSONObject().put("method", method).put("path", path)
            .put("body", body ?: JSONObject.NULL).put("coalesce", coalesce ?: "")
        outbox.enqueue(OutboxOp(key, OpKind.Call, 0, payload.toString()))
        return key
    }

    /** Войти на сервер с этого телефона. */
    suspend fun signIn(login: String, password: String, device: String, platform: String, code: String? = null) =
        api.signIn(login, password, device, platform, code)

    /** Вложения с путями на сервере вместо путей на телефоне. */
    private fun withRemote(media: List<Attachment>, remote: Map<String, String>) =
        media.map { a -> remote[a.id]?.let { a.copy(path = it) } ?: a }

    private suspend fun send(op: OutboxOp): JSONObject? {
        val c = codec()
        val remote = uploads.doneFor(op.key).orEmpty()
        return when (op.kind) {
            OpKind.CreatePost -> {
                val post = c.postOf(JSONObject(op.payload))
                c.postJson(api.createPost(post.copy(media = withRemote(post.media, remote)), op.key))
            }
            OpKind.Like, OpKind.Unlike -> {
                api.like(op.target, op.kind == OpKind.Like, op.key)
                null
            }
            OpKind.SendMessage -> {
                val m = c.messageOf(JSONObject(op.payload))
                val body = c.messageJson(m.copy(attachments = withRemote(m.attachments, remote)))
                if (op.target == ru.wishka.memory.data.PERSONAL_CHAT_ID.toLong()) {
                    // «Личное»: сервер сам знает, какая это переписка; device — чтобы этот телефон
                    // не получил своё же сообщение второй раз по живому каналу
                    api.send("POST", "/v1/chats/self/messages", body.put("device", session.deviceId.orEmpty()), op.key)
                } else api.sendRaw(op.target.toInt(), body, op.key)
            }
            OpKind.CreateStory -> {
                val story = c.storyOf(JSONObject(op.payload))
                val media = story.media?.let { withRemote(listOf(it), remote).first() }
                val body = JSONObject().put("text", story.text).put("bg", story.bg).put("seed", story.seed).put("close", story.closeFriends)
                media?.let { body.put("media", c.attachmentJson(it)) }
                api.send("POST", "/v1/stories", body, op.key)
            }
            OpKind.CreateGroupPost -> {
                val p = JSONObject(op.payload)
                val post = c.postOf(p.getJSONObject("post"))
                api.send("POST", "/v1/communities/${p.getInt("community")}/posts", c.postJson(post.copy(media = withRemote(post.media, remote))), op.key)
            }
            OpKind.CreatePrism -> {
                val prism = c.prismOf(JSONObject(op.payload))
                val body = JSONObject().put("caption", prism.caption).put("music", prism.music).put("seed", prism.seed).put("durationMs", prism.durationMs)
                prism.video?.let { body.put("video", c.attachmentJson(withRemote(listOf(it), remote).first())) }
                prism.cover?.let { body.put("cover", c.attachmentJson(withRemote(listOf(it), remote).first())) }
                api.send("POST", "/v1/prisms", body, op.key)
            }
            OpKind.CreateComment -> {
                val p = JSONObject(op.payload)
                val comment = c.commentOf(p.getJSONObject("comment"))
                api.send("POST", "/v1/posts/${p.getLong("post")}/comments", api.commentBody(comment.copy(media = withRemote(comment.media, remote))), op.key)
            }
            OpKind.SaveCommunity -> {
                val g = c.groupOf(JSONObject(op.payload))
                // Путь на сервере: только что загружено, уже было там — или фото не отправляем
                fun fix(a: Attachment): Attachment? = (remote[a.id] ?: remoteFor(a.path))?.let { a.copy(path = it) }
                val sent = g.copy(cover = g.cover?.let(::fix), shop = g.shop.map { pr -> pr.copy(photos = pr.photos.mapNotNull(::fix)) })
                val answer = api.send("PATCH", "/v1/communities/${op.target}", api.communityBody(sent), op.key)
                // Свои файлы теперь и на сервере — запомнить их адреса
                val byId = communityMedia(g).associateBy { it.id }
                for (a in communityMedia(sent)) byId[a.id]?.let { rememberRemote(it.path, a.path) }
                answer
            }
            OpKind.Call -> {
                val p = JSONObject(op.payload)
                api.send(p.getString("method"), p.getString("path"), p.optJSONObject("body"), op.key)
            }
        }
    }

    /**
     * Один проход: догрузить, что можно (не больше maxUploads файлов за раз),
     * потом отправить готовое из очереди. Нет сети — вернётся offline.
     */
    suspend fun pump(maxUploads: Int = 3, onProgress: (UploadJob) -> Unit = {}): PumpResult {
        val touched = LinkedHashMap<String, UploadJob>()
        var offline = false
        var authLost = false
        for (i in 0 until maxUploads) {
            val j = uploads.runOnce { step -> touched[step.id] = step; onProgress(step) } ?: break
            touched[j.id] = j
            if (j.state == UploadState.Waiting && j.error == NetError.Kind.Offline.name) { offline = true; break }
        }
        val sent = mutableListOf<Pair<OutboxOp, JSONObject?>>()
        val failed = mutableListOf<OutboxOp>()
        if (!offline) {
            val r = outbox.flush(
                ready = { op -> op.kind == OpKind.Like || op.kind == OpKind.Unlike || op.kind == OpKind.Call || uploads.doneFor(op.key) != null },
                failedDeps = { op -> uploads.failedFor(op.key) },
                send = ::send,
                onSent = { op, answer ->
                    sent += op to answer
                    uploads.clearOwner(op.key)
                    rememberServerId(op, answer)
                },
                onFailed = { op, _ -> failed += op },
            )
            offline = r.offline
            authLost = r.authLost
        }
        return PumpResult(touched.values.toList(), sent, failed, offline, authLost)
    }

    /**
     * Номер, который сервер дал записи или истории, — запоминается в кэше:
     * отправка могла пройти в фоне (NetWorker), без экрана, и приложение
     * подхватит номер при следующем открытии (takeServerIds).
     */
    private fun rememberServerId(op: OutboxOp, answer: JSONObject?) {
        // «Личное»: номер — время сервера (по нему удаляют); local — номер сообщения на телефоне
        if (op.kind == OpKind.SendMessage && op.target == ru.wishka.memory.data.PERSONAL_CHAT_ID.toLong()) {
            val sentAt = answer?.optLong("sentAt") ?: return
            val local = runCatching { JSONObject(op.payload).optLong("id") }.getOrDefault(0L)
            if (sentAt <= 0 || local == 0L) return
            val o = JSONObject().put("kind", op.kind.id).put("local", local).put("server", sentAt).put("key", op.key)
            runCatching { cache.put(SENT + op.key, o.toString(), clock()) }
            return
        }
        if (op.kind != OpKind.CreatePost && op.kind != OpKind.CreateStory && op.kind != OpKind.CreateGroupPost && op.kind != OpKind.CreatePrism && op.kind != OpKind.CreateComment) return
        val id = answer?.optLong("id") ?: return
        if (id <= 0) return
        val o = JSONObject().put("kind", op.kind.id).put("local", op.target).put("server", id).put("key", op.key)
        runCatching { cache.put(SENT + op.key, o.toString(), clock()) }
    }

    /** Отправленные записи и истории: (вид, номер на телефоне, номер сервера, ключ очереди). Забираются один раз. */
    fun takeServerIds(): List<SentId> {
        val keys = runCatching { cache.keys(SENT) }.getOrDefault(emptyList())
        val all = keys.mapNotNull { k ->
            val o = cache.get(k)?.value?.let { runCatching { JSONObject(it) }.getOrNull() }
            cache.remove(k)
            o?.let { SentId(OpKind.of(it.optString("kind")) ?: return@let null, it.optLong("local"), it.optLong("server"), it.optString("key")) }
        }
        // Удалили на телефоне, пока оно уходило: дошло — удалить и на сервере
        val (dropped, kept) = all.partition {
            cache.get(DROP + it.key) != null || (it.kind == OpKind.SendMessage && cache.get(DROP_MESSAGE + it.localId) != null)
        }
        for (d in dropped) {
            runCatching { cache.remove(DROP + d.key) }
            runCatching { cache.remove(DROP_MESSAGE + d.localId) }
            val path = when (d.kind) {
                OpKind.CreateStory -> "/v1/stories/${d.serverId}"
                OpKind.SendMessage -> "/v1/chats/self/messages/${d.serverId}"
                OpKind.CreateComment -> "/v1/comments/${d.serverId}"
                else -> "/v1/posts/${d.serverId}"
            }
            queueCall("DELETE", path)
        }
        return kept
    }

    /**
     * Удалили то, что ещё не ушло (запись, PRISM): ждёт в очереди — снять
     * вместе с загрузками; уже уходит — удалить на сервере, когда придёт номер.
     */
    fun discard(key: String) {
        if (key.isEmpty()) return
        // Метка — всегда: действие могло уже уходить прямо сейчас
        runCatching { cache.put(DROP + key, "1", clock()) }
        if (outbox.get(key) != null) {
            outbox.remove(key)
            uploads.all().filter { it.owner == key }.forEach { uploads.remove(it.id) }
        }
    }

    /**
     * Сообщение «Личного» удалили, а его уже нет в очереди, но и времени сервера
     * ещё нет (как раз уходит): удалить на сервере, когда оно придёт.
     */
    fun dropPersonalMessage(messageId: Long) {
        runCatching { cache.put(DROP_MESSAGE + messageId, "1", clock()) }
    }

    /** Ключи очереди для ещё не ушедших сообщений «Личного» (все или одного). */
    fun queuedPersonal(messageId: Long? = null): List<String> = outbox.all().filter { op ->
        op.kind == OpKind.SendMessage && op.target == ru.wishka.memory.data.PERSONAL_CHAT_ID.toLong() &&
            (messageId == null || runCatching { JSONObject(op.payload).optLong("id") }.getOrDefault(0L) == messageId)
    }.map { it.key }

    /** Правка ещё не ушедшей записи: в очереди — уже новый текст и вложения. */
    fun updateQueuedPost(key: String, post: Post) {
        val op = outbox.get(key) ?: return
        val json = codec().postJson(post.copy(outboxKey = ""))
        val payload = when (op.kind) {
            OpKind.CreatePost -> json
            OpKind.CreateGroupPost -> JSONObject(op.payload).put("post", json)
            else -> return
        }
        outbox.replacePayload(key, payload.toString())
        // Убранные при правке фото больше не загружаем (их файлы уже удалены)
        val keep = post.media.map { it.id }.toSet()
        uploads.all().filter { it.owner == key && it.attachmentId !in keep }.forEach { uploads.remove(it.id) }
    }

    /**
     * Сеть вернулась: что ждало из-за «нет сети», пробуем сразу, без
     * накопленной паузы (паузы после ошибок сервера — остаются).
     */
    fun wake() {
        outbox.all().filter { it.error == NetError.Kind.Offline.name && it.nextAt > 0 }.forEach { outbox.retryNow(it.key) }
        uploads.all().filter { it.state == UploadState.Waiting && it.error == NetError.Kind.Offline.name }
            .forEach { uploads.save(it.copy(nextAt = 0, attempts = 0)) }
    }

    /** Есть ли что делать: загрузки или очередь. */
    val busy: Boolean
        get() = outbox.count > 0 || uploads.all().any { it.state == UploadState.Waiting || it.state == UploadState.Uploading }

    /** Ближайший момент, когда есть смысл пробовать снова (мс); 0 — сейчас. */
    fun nextAttemptAt(): Long {
        val times = outbox.all().map { it.nextAt } + uploads.all().filter { it.state == UploadState.Waiting }.map { it.nextAt }
        return times.minOrNull() ?: 0
    }

    companion object {
        /** Ключи кэша: номер сервера у отправленного. */
        const val SENT = "sent:"

        /** Ключи кэша: адрес на сервере у файла на телефоне. */
        const val REMOTE = "remote:"

        /** Ключи кэша: удалено на телефоне, пока уходило. */
        const val DROP = "drop:"

        /** Ключи кэша: сообщение «Личного» удалено, пока уходило (по номеру на телефоне). */
        const val DROP_MESSAGE = "dropmsg:"

        /** Демо: встроенный сервер и кэш в памяти — для тестов и пока нет аккаунта. */
        fun demo(clock: () -> Long, me: () -> User, cache: OfflineCache = MemoryCache(), chunkSize: Int = TusClient.DEFAULT_CHUNK, tokens: KeyValueStore? = null, login: String = "demo"): Net =
            Net(DemoServer(me, clock), cache, clock, me, tokens = tokens, login = login, chunkSize = chunkSize)
    }
}
