package ru.wishka.memory.data.net

import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import org.json.JSONArray
import org.json.JSONObject
import ru.wishka.memory.data.Directory
import ru.wishka.memory.data.Message
import ru.wishka.memory.data.Post
import ru.wishka.memory.data.StateStore
import ru.wishka.memory.data.User

/**
 * Клиент API Memory (контракт — docs/openapi.yaml). Знает пути и формат,
 * но не то, как запрос летит: это Transport (OkHttp или демо-сервер).
 *
 * Записи и сообщения в JSON — тем же кодеком, что сохранение на телефоне
 * (StateStore.Codec): один формат и на диске, и в сети.
 *
 * Все изменения несут Idempotency-Key: если ответ потерялся и очередь
 * повторит запрос, сервер вернёт тот же результат, а не создаст дубль.
 */
class Api(
    private val transport: Transport,
    private val me: () -> User,
    /** Вход на сервер (токены); null — без входа (тесты сети без авторизации). */
    val session: Session? = null,
) {
    private fun codec() = StateStore.Codec(me())

    /**
     * Запрос с токеном; не 2xx — NetError, нет сети — NetError(Offline).
     * 401 — обновить токен и повторить один раз; не обновился — сессия
     * стёрта, наружу NetError(Auth).
     */
    suspend fun call(request: HttpRequest): HttpResponse {
        val used = session?.access
        val first = raw(request)
        if (first.code != 401 || request.path.startsWith("/v1/auth/")) return checked(first)
        val s = session ?: return checked(first)
        if (s.refresh == null || !refreshTokens(stale = used)) return checked(first)
        return checked(raw(request))
    }

    private suspend fun raw(request: HttpRequest): HttpResponse {
        val headers = request.headers.toMutableMap()
        session?.access?.let { headers["Authorization"] = "Bearer $it" }
        headers.putIfAbsent("Accept", "application/json")
        return try {
            transport.send(request.copy(headers = headers))
        } catch (e: Throwable) {
            if (e is kotlinx.coroutines.CancellationException) throw e
            throw NetError.of(e)
        }
    }

    private fun checked(r: HttpResponse): HttpResponse {
        if (!r.ok) throw NetError.of(r)
        return r
    }

    /**
     * Обновления — по одному: токен обновления одноразовый, и второй
     * параллельный запрос с тем же токеном получил бы 401 — сессия стёрлась
     * бы, человека выкинуло бы из аккаунта.
     */
    private val refreshLock = Mutex()

    /**
     * Новая пара токенов по токену обновления. false — не вышло (вышли с этого устройства).
     * stale — токен доступа, с которым получили 401: если пока ждали очереди
     * его уже сменили, обновлять снова не нужно — просто повторить запрос.
     */
    suspend fun refreshTokens(stale: String? = null): Boolean {
        refreshLock.withLock {
            val s = session ?: return false
            if (stale != null && s.access != null && s.access != stale) return true
            val token = s.refresh ?: return false
            val r = raw(HttpRequest("POST", "/v1/auth/refresh", body = JSONObject().put("refresh", token).toString().toByteArray(), contentType = JSON))
            if (r.code == 401 || r.code == 403) {
                s.clear()
                return false
            }
            checked(r)
            s.save(parse(r))
            return true
        }
    }

    // ── Вход и устройства ────────────────────────────────────────────

    /**
     * Войти: логин, пароль, это устройство («Pixel 8», «android»). code —
     * двухфакторный вход: 6 цифр из приложения-аутентификатора или резервный
     * код; нужен — NetError.secondFactor.
     */
    suspend fun signIn(login: String, password: String, device: String, platform: String, code: String? = null) {
        val body = JSONObject().put("login", login).put("password", password)
            .put("device", JSONObject().put("name", device).put("platform", platform))
        if (!code.isNullOrBlank()) body.put("code", code.trim())
        val r = call(HttpRequest("POST", "/v1/auth/login", body = body.toString().toByteArray(), contentType = JSON))
        session?.save(parse(r))
    }

    /**
     * Новый аккаунт на сервере (настоящем; демо-серверу не нужен — он
     * пускает любого). 409 — логин занят: NetError(Conflict).
     */
    suspend fun register(login: String, password: String, name: String, device: String, platform: String) {
        val body = JSONObject().put("login", login).put("password", password).put("name", name)
            .put("device", JSONObject().put("name", device).put("platform", platform))
        val r = call(HttpRequest("POST", "/v1/auth/register", body = body.toString().toByteArray(), contentType = JSON))
        session?.save(parse(r))
    }

    // ── Двухфакторный вход (docs/API.md) ──────────────────────────────

    /** Включён ли и сколько осталось резервных кодов. */
    suspend fun twoFactorStatus(): TwoFactorStatus =
        getJson("/v1/me/2fa").let { TwoFactorStatus(it.optBoolean("enabled"), it.optInt("recoveryLeft")) }

    /** Шаг 1: по паролю — секрет (base32) и ссылка otpauth:// для приложения-аутентификатора. */
    suspend fun twoFactorSetup(password: String): Pair<String, String> =
        sendJson("POST", "/v1/me/2fa/setup", JSONObject().put("password", password), null).let { it.optString("secret") to it.optString("uri") }

    /** Шаг 2: код из приложения — включено; ответ — резервные коды (показать один раз). */
    suspend fun twoFactorEnable(code: String): List<String> =
        strings(sendJson("POST", "/v1/me/2fa/enable", JSONObject().put("code", code.trim()), null).optJSONArray("recovery"))

    suspend fun twoFactorDisable(password: String, code: String) {
        sendJson("POST", "/v1/me/2fa/disable", JSONObject().put("password", password).put("code", code.trim()), null)
    }

    suspend fun twoFactorRecovery(password: String, code: String): List<String> =
        strings(sendJson("POST", "/v1/me/2fa/recovery", JSONObject().put("password", password).put("code", code.trim()), null).optJSONArray("recovery"))

    private fun strings(a: JSONArray?): List<String> = if (a == null) emptyList() else (0 until a.length()).map { a.optString(it) }

    /** Выйти с этого устройства: токены на сервере отзываются. */
    suspend fun signOut() {
        runCatching { call(HttpRequest("POST", "/v1/auth/logout")) }
        session?.clear()
    }

    suspend fun devices(): List<DeviceInfo> {
        val arr = getJson("/v1/devices").optJSONArray("items") ?: JSONArray()
        return (0 until arr.length()).mapNotNull { i ->
            arr.optJSONObject(i)?.let { d ->
                DeviceInfo(d.optString("id"), d.optString("name"), d.optString("platform"), d.optLong("lastSeen"), d.optBoolean("current"))
            }
        }
    }

    suspend fun revokeDevice(id: String) {
        call(HttpRequest("DELETE", "/v1/devices/$id"))
    }

    suspend fun revokeOtherDevices() {
        call(HttpRequest("POST", "/v1/devices/revoke-others"))
    }

    /** Профиль с сервера; null — на сервере его ещё нет (первый вход). */
    suspend fun profile(): ProfileSync? = try {
        val o = getJson("/v1/me")
        ProfileSync(o, o.optLong("updatedAt"))
    } catch (e: NetError) {
        if (e.code == 404) null else throw e
    }

    // ── Люди ─────────────────────────────────────────────────────────

    /** Поиск людей на сервере (от 2 знаков): они же попадают в справочник. */
    suspend fun searchUsers(query: String): List<User> {
        val arr = getJson("/v1/users", mapOf("q" to query)).optJSONArray("items") ?: JSONArray()
        return (0 until arr.length()).mapNotNull { Directory.remember(arr.optJSONObject(it)) }
    }

    /** Человек по номеру (имя, ключ шифрования). */
    suspend fun user(id: Int): User? = Directory.remember(getJson("/v1/users/$id"))

    /** Личная переписка с человеком: номер выбирает сервер, у пары она одна. */
    suspend fun directChat(userId: Int): Int =
        sendJson("POST", "/v1/chats/direct", JSONObject().put("user", userId), null).getInt("id")

    /** Свой открытый ключ — чтобы собеседники могли писать в секретную переписку. */
    suspend fun putKey(publicKey: ByteArray) {
        sendJson("PUT", "/v1/me/key", JSONObject().put("publicKey", java.util.Base64.getEncoder().encodeToString(publicKey)), null)
    }

    // ── Подписки ─────────────────────────────────────────────────────

    /** Подписаться: ответ — "following" (открытый профиль) или "requested" (заявка). */
    suspend fun follow(userId: Int): String = sendJson("PUT", "/v1/users/$userId/follow", JSONObject(), null).optString("state")

    private suspend fun people(path: String): List<User> {
        val arr = getJson(path).optJSONArray("items") ?: JSONArray()
        return (0 until arr.length()).mapNotNull { Directory.remember(arr.optJSONObject(it)) }
    }

    /** На кого я подписан. */
    suspend fun following(): List<User> = people("/v1/me/following")

    /** Мои заявки, которые ещё ждут ответа. */
    suspend fun sentRequests(): List<User> = people("/v1/me/sent")

    /** Заявки ко мне. */
    suspend fun followRequests(): List<User> = people("/v1/me/requests")

    /** «Интересное»: записи людей, на которых я не подписан. */
    suspend fun explore(cursor: String?, limit: Int = PAGE): Page<Post> = posts(getJson("/v1/explore", query(cursor, limit)))

    // ── Комментарии и истории ────────────────────────────────────────

    /** Комментарии к записи по порядку (до 100 — больше под одной записью не показываем). */
    suspend fun comments(postId: Long): List<ru.wishka.memory.data.Comment> {
        val arr = getJson("/v1/posts/$postId/comments", mapOf("limit" to "100")).optJSONArray("items") ?: JSONArray()
        val c = codec()
        return (0 until arr.length()).mapNotNull { i -> arr.optJSONObject(i)?.let { runCatching { c.commentOf(it) }.getOrNull() } }
    }

    /** Комментарий: ответ — он же с номером сервера. */
    suspend fun addComment(postId: Long, comment: ru.wishka.memory.data.Comment, key: String): ru.wishka.memory.data.Comment {
        val c = codec()
        return c.commentOf(sendJson("POST", "/v1/posts/$postId/comments", commentBody(comment), key))
    }

    /** Тело нового комментария: текст, ответ кому, стикер, фото/видео/гифки. */
    fun commentBody(comment: ru.wishka.memory.data.Comment): JSONObject {
        val c = codec()
        val body = JSONObject().put("text", comment.text).put("replyTo", comment.replyTo)
        comment.sticker?.let { body.put("sticker", c.attachmentJson(it)) }
        if (comment.media.isNotEmpty()) body.put("media", JSONArray(comment.media.map { c.attachmentJson(it) }))
        return body
    }

    /** Живые истории тех, на кого подписан, и свои; второе — смотрел ли я её. */
    suspend fun stories(): List<Pair<ru.wishka.memory.data.Story, Boolean>> {
        val arr = getJson("/v1/stories").optJSONArray("items") ?: JSONArray()
        val c = codec()
        return (0 until arr.length()).mapNotNull { i ->
            arr.optJSONObject(i)?.let { o -> runCatching { c.storyOf(o) to o.optBoolean("seen") }.getOrNull() }
        }
    }

    // ── Аккаунт и модерация ──────────────────────────────────────────

    /** Удалить аккаунт на сервере со всем, что в нём (нужен пароль). */
    suspend fun deleteMe(password: String) {
        sendJson("DELETE", "/v1/me", JSONObject().put("password", password), null)
    }

    /** Сменить пароль на сервере; остальные устройства выходят. */
    suspend fun changePassword(current: String, new: String) {
        sendJson("PUT", "/v1/me/password", JSONObject().put("current", current).put("new", new), null)
    }

    /** Кого я заблокировал (номера на сервере). */
    suspend fun blocked(): List<Int> {
        val arr = getJson("/v1/me/blocked").optJSONArray("ids") ?: JSONArray()
        return (0 until arr.length()).map { arr.optInt(it) }
    }

    /** Мои переписки на сервере (личные и группы) — JSON как есть. */
    suspend fun chats(): List<JSONObject> {
        val arr = getJson("/v1/chats").optJSONArray("items") ?: JSONArray()
        return (0 until arr.length()).mapNotNull { arr.optJSONObject(it) }
    }

    /** Скачать загруженный файл (GET /v1/uploads/{id}) — фото чужой записи или сообщения. */
    suspend fun download(path: String): ByteArray = call(HttpRequest("GET", path, headers = mapOf("Accept" to "*/*"))).body

    private suspend fun getJson(path: String, query: Map<String, String> = emptyMap()): JSONObject =
        parse(call(HttpRequest("GET", path, query)))

    private suspend fun sendJson(method: String, path: String, body: JSONObject, key: String?): JSONObject {
        val headers = if (key != null) mapOf("Idempotency-Key" to key) else emptyMap()
        val r = call(HttpRequest(method, path, headers = headers, body = body.toString().toByteArray(Charsets.UTF_8), contentType = JSON))
        return if (r.body.isEmpty()) JSONObject() else parse(r)
    }

    private fun parse(r: HttpResponse): JSONObject =
        runCatching { JSONObject(r.text) }.getOrElse { throw NetError(NetError.Kind.BadData, r.code, "Не JSON") }

    private fun query(cursor: String?, limit: Int): Map<String, String> =
        buildMap { put("limit", limit.toString()); if (cursor != null) put("cursor", cursor) }

    private fun posts(o: JSONObject): Page<Post> {
        val c = codec()
        val arr = o.optJSONArray("items") ?: JSONArray()
        val items = (0 until arr.length()).mapNotNull { i -> arr.optJSONObject(i)?.let { runCatching { c.postOf(it) }.getOrNull() } }
        return Page(items, o.optString("next").ifEmpty { null }.takeUnless { o.isNull("next") })
    }

    // ── Записи ───────────────────────────────────────────────────────

    /** Лента: новые сверху, по limit штук; cursor — из прошлой страницы. */
    suspend fun feed(cursor: String?, limit: Int = PAGE): Page<Post> = posts(getJson("/v1/feed", query(cursor, limit)))

    suspend fun userPosts(userId: Int, cursor: String?, limit: Int = PAGE): Page<Post> =
        posts(getJson("/v1/users/$userId/posts", query(cursor, limit)))

    /**
     * Опубликовать. media — уже загруженные файлы: путь вложения заменён
     * адресом загрузки (Upload-Location tus). Ответ — запись с номером сервера.
     */
    suspend fun createPost(post: Post, key: String): Post {
        val c = codec()
        val o = sendJson("POST", "/v1/posts", c.postJson(post), key)
        return c.postOf(o)
    }

    /** Чек-ины друзей, где меня отметили «вместе с», а я ещё не ответил. */
    suspend fun witnessRequests(): List<Post> = posts(getJson("/v1/me/witness")).items

    /** Мои отложенные записи — ещё не вышли, видны только мне. */
    suspend fun scheduled(): List<Post> = posts(getJson("/v1/me/scheduled")).items

    /** Живой чат группы: последние (или новее after) и сколько участников на связи. */
    suspend fun communityChat(id: Int, after: Long = 0): Pair<List<ru.wishka.memory.data.RoomMessage>, Int> {
        val o = getJson("/v1/communities/$id/chat" + if (after > 0) "?after=$after" else "")
        val arr = o.optJSONArray("items") ?: JSONArray()
        return (0 until arr.length()).mapNotNull { i -> arr.optJSONObject(i)?.let(::roomMessage) } to o.optInt("online")
    }

    /** Сообщение живого чата из JSON сервера. */
    fun roomMessage(o: JSONObject): ru.wishka.memory.data.RoomMessage {
        ru.wishka.memory.data.Directory.remember(o.optJSONObject("authorInfo"))
        return ru.wishka.memory.data.RoomMessage(
            o.optLong("id"), o.optInt("community"), ru.wishka.memory.data.Directory.local(o.optInt("author")),
            o.optString("text"), o.optLong("sentAt"), o.optLong("replyTo"),
        )
    }

    /** Статистика автора за days дней; часы — в местное время. */
    suspend fun stats(days: Int, offsetHours: Int): ru.wishka.memory.data.AuthorStats =
        ru.wishka.memory.data.AuthorStatsMath.parse(getJson("/v1/me/stats", mapOf("days" to "$days")), offsetHours)

    /** «Мгновения»: мои и тех, на кого я подписан, за сутки. */
    suspend fun moments(): List<ru.wishka.memory.data.Moment> {
        val arr = getJson("/v1/moments").optJSONArray("items") ?: JSONArray()
        return (0 until arr.length()).mapNotNull { i ->
            arr.optJSONObject(i)?.let { o ->
                ru.wishka.memory.data.Directory.remember(o.optJSONObject("authorInfo"))
                ru.wishka.memory.data.Moment(
                    ru.wishka.memory.data.Directory.local(o.optInt("user")), o.optString("text"), o.optString("emoji"), o.optLong("createdAt"),
                )
            }
        }
    }

    /** Серия целиком: части, которые мне видны, по порядку; жду ли продолжения. */
    suspend fun series(id: Long): Pair<List<Post>, Boolean> {
        val o = getJson("/v1/series/$id")
        return posts(o).items to o.optBoolean("following")
    }

    // ── Заметки читателей ──────────────────────────────────────────────

    /** Заметки к записи (показанные сверху) и можно ли мне написать свою. */
    suspend fun notes(postId: Long): Pair<List<ru.wishka.memory.data.NoteItem>, Boolean> {
        val o = getJson("/v1/posts/$postId/notes")
        val arr = o.optJSONArray("items") ?: JSONArray()
        return (0 until arr.length()).mapNotNull { arr.optJSONObject(it)?.let(ru.wishka.memory.data.ReaderNotes::parse) } to o.optBoolean("canWrite")
    }

    suspend fun addNote(postId: Long, text: String, source: String, key: String): ru.wishka.memory.data.NoteItem =
        ru.wishka.memory.data.ReaderNotes.parse(sendJson("POST", "/v1/posts/$postId/notes", JSONObject().put("text", text).put("source", source), key))

    /** helpful: true/false — оценить, null — снять оценку. */
    suspend fun rateNote(noteId: Long, helpful: Boolean?): ru.wishka.memory.data.NoteItem =
        ru.wishka.memory.data.ReaderNotes.parse(
            if (helpful == null) sendJson("DELETE", "/v1/notes/$noteId/rating", JSONObject(), null)
            else sendJson("PUT", "/v1/notes/$noteId/rating", JSONObject().put("helpful", helpful), null),
        )

    suspend fun deleteNote(noteId: Long) {
        sendJson("DELETE", "/v1/notes/$noteId", JSONObject(), null)
    }

    /** Одна запись — свежая (например, когда под ней появилась заметка). */
    suspend fun post(postId: Long): Post = codec().postOf(getJson("/v1/posts/$postId"))

    /** «Капсулы встречи»: отправленные и полученные (запечатанные мне — без текста). */
    suspend fun capsules(): List<ru.wishka.memory.data.Capsule> {
        val c = codec()
        val arr = getJson("/v1/capsules").optJSONArray("items") ?: JSONArray()
        return (0 until arr.length()).mapNotNull { i -> arr.optJSONObject(i)?.let { runCatching { c.capsuleOf(it) }.getOrNull() } }
    }

    suspend fun like(postId: Long, liked: Boolean, key: String) {
        sendJson(if (liked) "PUT" else "DELETE", "/v1/posts/$postId/like", JSONObject(), key)
    }

    // ── Переписка ────────────────────────────────────────────────────

    /** История переписки: от новых к старым, before — курсор. */
    suspend fun messages(chatId: Int, cursor: String?, limit: Int = PAGE): Page<Message> {
        val o = getJson("/v1/chats/$chatId/messages", query(cursor, limit))
        val c = codec()
        val arr = o.optJSONArray("items") ?: JSONArray()
        val items = (0 until arr.length()).mapNotNull { i -> arr.optJSONObject(i)?.let { runCatching { c.messageOf(it) }.getOrNull() } }
        return Page(items, o.optString("next").ifEmpty { null }.takeUnless { o.isNull("next") })
    }

    /** Любой запрос из очереди (группы, «прочитано», профиль): метод, путь, тело. */
    suspend fun send(method: String, path: String, body: JSONObject?, key: String): JSONObject {
        if (body == null) {
            val r = call(HttpRequest(method, path, headers = mapOf("Idempotency-Key" to key)))
            return if (r.body.isEmpty()) JSONObject() else parse(r)
        }
        return sendJson(method, path, body, key)
    }

    /** Сообщение как есть (JSON) — ответ сервера тоже JSON: с номером и sentAt. */
    suspend fun sendRaw(chatId: Int, message: JSONObject, key: String): JSONObject =
        sendJson("POST", "/v1/chats/$chatId/messages", message, key)

    suspend fun sendMessage(chatId: Int, message: Message, key: String): Message {
        val c = codec()
        return c.messageOf(sendJson("POST", "/v1/chats/$chatId/messages", c.messageJson(message), key))
    }

    // ── Сообщества, PRISM, «Актуальное» ──────────────────────────────

    /** Сообщество с сервера: создатель — в справочник, номер — как на телефоне. */
    private fun group(o: JSONObject): ru.wishka.memory.data.Group {
        Directory.remember(o.optJSONObject("ownerInfo"))
        val g = codec().groupOf(o)
        return g.copy(ownerId = Directory.local(g.ownerId))
    }

    private fun groups(o: JSONObject): List<ru.wishka.memory.data.Group> {
        val arr = o.optJSONArray("items") ?: JSONArray()
        return (0 until arr.length()).mapNotNull { i -> arr.optJSONObject(i)?.let { runCatching { group(it) }.getOrNull() } }
    }

    /** Поиск сообществ (q == null — самые большие). */
    suspend fun communities(q: String? = null): List<ru.wishka.memory.data.Group> =
        groups(getJson("/v1/communities", if (q.isNullOrBlank()) emptyMap() else mapOf("q" to q)))

    /** Сообщества, где я состою (и свои). */
    suspend fun myCommunities(): List<ru.wishka.memory.data.Group> = groups(getJson("/v1/me/communities"))

    suspend fun community(id: Int): ru.wishka.memory.data.Group = group(getJson("/v1/communities/$id"))

    /** Новое сообщество; ответ — оно же с номером сервера. */
    suspend fun createCommunity(g: ru.wishka.memory.data.Group, key: String): ru.wishka.memory.data.Group {
        val body = communityBody(g)
        return group(sendJson("POST", "/v1/communities", body, key))
    }

    /** Тело сообщества для сервера: без записей и того, что считает сервер. */
    fun communityBody(g: ru.wishka.memory.data.Group): JSONObject = codec().groupJson(g).apply {
        listOf("posts", "members", "joined", "mine", "muted", "ownerId", "id").forEach { remove(it) }
    }

    suspend fun communityPosts(id: Int, cursor: String?, limit: Int = PAGE): Page<Post> =
        posts(getJson("/v1/communities/$id/posts", query(cursor, limit)))

    /** PRISM всех, новые сверху. */
    suspend fun prisms(cursor: String?, limit: Int = PAGE): Page<ru.wishka.memory.data.Prism> {
        val o = getJson("/v1/prisms", query(cursor, limit))
        val c = codec()
        val arr = o.optJSONArray("items") ?: JSONArray()
        val items = (0 until arr.length()).mapNotNull { i -> arr.optJSONObject(i)?.let { runCatching { c.prismOf(it) }.getOrNull() } }
        return Page(items, o.optString("next").ifEmpty { null }.takeUnless { o.isNull("next") })
    }

    /**
     * «Актуальное» человека и истории в нём (даже старше суток). Номера
     * подборок чужих людей — отрицательные: свои подборки на телефоне
     * нумеруются с 1, так они не пересекутся.
     */
    suspend fun highlights(userId: Int, own: Boolean = false): Pair<List<ru.wishka.memory.data.Highlight>, List<ru.wishka.memory.data.Story>> {
        val arr = getJson("/v1/users/$userId/highlights").optJSONArray("items") ?: JSONArray()
        val c = codec()
        val hs = ArrayList<ru.wishka.memory.data.Highlight>()
        val stories = LinkedHashMap<Long, ru.wishka.memory.data.Story>()
        for (i in 0 until arr.length()) {
            val o = arr.optJSONObject(i) ?: continue
            val h = runCatching { c.highlightOf(o) }.getOrNull() ?: continue
            val id = if (own) h.id else -(userId.toLong() * 1000 + i + 1)
            hs += h.copy(id = id, ownerId = Directory.local(h.ownerId))
            val list = o.optJSONArray("storyList") ?: JSONArray()
            for (j in 0 until list.length()) list.optJSONObject(j)?.let { so -> runCatching { c.storyOf(so) }.getOrNull()?.let { stories[it.id] = it } }
        }
        return hs to stories.values.toList()
    }

    // ── «Личное» ─────────────────────────────────────────────────────

    /** Номер «Личного» на сервере (заводится при первом обращении). */
    suspend fun personalChatId(): Int = sendJson("POST", "/v1/chats/self", JSONObject(), null).optInt("id")

    /**
     * Сообщения «Личного» — JSON как есть (с полем device), новые сверху,
     * все (страницами по 100), но не больше maxPages страниц. Второе — всё ли пришло.
     */
    suspend fun personalMessages(maxPages: Int = 30): Pair<List<JSONObject>, Boolean> {
        val out = ArrayList<JSONObject>()
        var cursor: String? = null
        repeat(maxPages) {
            val o = getJson("/v1/chats/self/messages", query(cursor, 100))
            val arr = o.optJSONArray("items") ?: JSONArray()
            for (i in 0 until arr.length()) arr.optJSONObject(i)?.let(out::add)
            cursor = o.optString("next").ifEmpty { null }.takeUnless { o.isNull("next") }
            if (cursor == null) return out to true
        }
        return out to false
    }

    // ── Звонки и эфиры (LiveKit) ─────────────────────────────────────

    /** Куда подключаться: адрес LiveKit, комната и токен. */
    data class RoomTicket(val id: Long, val url: String, val room: String, val token: String, val body: JSONObject)

    private fun ticket(o: JSONObject) = RoomTicket(o.optLong("id"), o.optString("url"), o.optString("room"), o.optString("token"), o)

    /** Позвонить (сервер проверит, можно ли, и позвонит собеседнику). */
    suspend fun startCall(userId: Int, video: Boolean, key: String): RoomTicket =
        ticket(sendJson("POST", "/v1/calls", JSONObject().put("to", userId).put("video", video), key))

    suspend fun acceptCall(id: Long): RoomTicket = ticket(sendJson("POST", "/v1/calls/$id/accept", JSONObject(), null))

    /** decline / end. */
    suspend fun callAction(id: Long, action: String) {
        sendJson("POST", "/v1/calls/$id/$action", JSONObject(), null)
    }

    /** Кто мне сейчас звонит (JSON: id, from, video, user). */
    suspend fun ringingCalls(): List<JSONObject> {
        val arr = getJson("/v1/calls/ringing").optJSONArray("items") ?: JSONArray()
        return (0 until arr.length()).mapNotNull { arr.optJSONObject(it) }.onEach { Directory.remember(it.optJSONObject("user")) }
    }

    /** Эфир с сервера: ведущий — в справочник. */
    fun liveOf(o: JSONObject): ru.wishka.memory.data.LiveStream {
        Directory.remember(o.optJSONObject("authorInfo"))
        return ru.wishka.memory.data.LiveStream(
            o.optLong("id"), Directory.local(o.optInt("host")), o.optString("title"), o.optLong("startedAt"),
            viewers = o.optInt("viewers"), peakViewers = o.optInt("viewers"), hearts = o.optInt("hearts"),
            friendsOnly = o.optBoolean("friendsOnly"), seed = (o.optLong("id") % 1000).toInt(), server = true,
        )
    }

    suspend fun lives(): List<ru.wishka.memory.data.LiveStream> {
        val arr = getJson("/v1/lives").optJSONArray("items") ?: JSONArray()
        return (0 until arr.length()).mapNotNull { i -> arr.optJSONObject(i)?.let { runCatching { liveOf(it) }.getOrNull() } }
    }

    suspend fun startLive(title: String, friendsOnly: Boolean, key: String): RoomTicket =
        ticket(sendJson("POST", "/v1/lives", JSONObject().put("title", title).put("friendsOnly", friendsOnly), key))

    suspend fun joinLive(id: Long): RoomTicket = ticket(sendJson("POST", "/v1/lives/$id/join", JSONObject(), null))

    companion object {
        const val PAGE = 20
        const val JSON = "application/json; charset=utf-8"
    }
}
