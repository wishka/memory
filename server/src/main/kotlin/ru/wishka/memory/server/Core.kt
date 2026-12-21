package ru.wishka.memory.server

import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.io.RandomAccessFile
import java.util.Base64
import java.util.concurrent.ConcurrentHashMap

/** Запрос, как его видит ядро (Ktor-обёртка — Main.kt). */
class Req(
    val method: String,
    val path: String,
    val query: Map<String, String> = emptyMap(),
    headers: Map<String, String> = emptyMap(),
    val body: ByteArray? = null,
) {
    private val h = headers.mapKeys { it.key.lowercase() }
    fun header(name: String): String? = h[name.lowercase()]
}

/** Ответ: код, заголовки и либо байты, либо файл (скачивание загрузки). */
class Resp(val code: Int, val headers: Map<String, String> = emptyMap(), val body: ByteArray = ByteArray(0), val file: File? = null, val contentType: String? = null) {
    val text: String get() = String(body, Charsets.UTF_8)
    fun json(): JSONObject = JSONObject(text)
}

/**
 * Сервер Memory — вся логика контракта (docs/openapi.yaml, docs/REALTIME.md):
 * вход и устройства, профиль, люди, лента, записи, «нравится», переписки и
 * группы, загрузки tus, живой канал. Без Ktor: так её проверяют тесты, а
 * Main.kt только переводит HTTP в Req/Resp.
 */
class Core(
    private val store: Store,
    private val dataDir: File,
    val hub: Hub = Hub(),
    /** Пуши (FCM); NoPush — выключены. */
    private val pusher: Pusher = NoPush,
    /** Где отправлять пуши — не в потоке запроса (тесты: сразу). */
    private val background: (Runnable) -> Unit = { pushPool.execute(it) },
    /** Логины модераторов (ADMINS): им — жалобы и админка /admin. */
    private val admins: Set<String> = emptySet(),
    /** Звонки и эфиры (LiveKit); null — выключены. */
    private val liveKit: LiveKit? = null,
    private val clock: () -> Long = System::currentTimeMillis,
) {
    private val uploadsDir = File(dataDir, "uploads").apply { mkdirs() }
    private val lock = Any()
    private val failures = ConcurrentHashMap<String, Pair<Int, Long>>()

    companion object {
        const val ACCESS_TTL = 15 * 60_000L
        const val MAX_UPLOAD = 2L * 1024 * 1024 * 1024
        const val MAX_TEXT = 2000
        /** Текст сообщения; секретное — конверт base64, он длиннее самого текста. */
        const val MAX_ENVELOPE = 64 * 1024
        const val MAX_TITLE = 60
        const val MAX_MEMBERS = 200
        const val TUS = "1.0.0"
        const val JSON = "application/json; charset=utf-8"
        private val LOGIN = Regex("^[a-z0-9._]{3,32}$")
        const val STORY_TTL = 24 * 60 * 60_000L
        const val MAX_COMMENT = 1000
        const val MAX_COMMENT_MEDIA = 4
        /** «Вместе с» в чек-ине: сколько друзей можно отметить. */
        const val MAX_WITH = 5
        /** Длина резервного кода двухфакторного входа без дефиса: «abcd-efgh». */
        const val RECOVERY_LEN = 8
        /** Заметки читателей: длина, сколько в сутки, сколько «полезно», чтобы показать. */
        const val MIN_NOTE = 10
        const val MAX_NOTE = 500
        const val MAX_NOTES_PER_DAY = 5
        const val NOTE_SHOW_MIN = 3
        /** Статистика: сколько просмотров принять за раз и сколько смотреть записей и просмотров. */
        const val MAX_VIEWS_BATCH = 200
        const val STATS_POSTS = 1_000
        const val STATS_VIEWS = 50_000
        const val DAY = 24 * 60 * 60_000L
        const val HOUR = 60 * 60_000L
        /** Живой чат сообщества: длина сообщения и сколько можно в минуту. */
        const val MAX_CHAT_TEXT = 1_000
        const val MAX_CHAT_PER_MINUTE = 20
        /** «Мгновение»: живёт сутки, до 60 знаков и короткий эмодзи. */
        const val MOMENT_TTL = 24 * 60 * 60_000L
        const val MAX_MOMENT = 60
        const val MAX_MOMENT_EMOJI = 8
        /** Подпись к одному фото в карусели. */
        const val MAX_CAPTION = 200
        /** Название серии («Продолжение следует»). */
        const val MAX_SERIES_TITLE = 60
        /** Сколько частей серии смотреть, считая номер следующей. */
        const val SERIES_SCAN = 500
        /** Текст капсулы встречи. */
        const val MAX_CAPSULE = 2_000
        /** Запечатанных капсул одному человеку — не больше. */
        const val MAX_SEALED = 10
        /** Отложить запись можно не дальше, чем на 60 дней вперёд. */
        const val MAX_SCHEDULE = 60L * 24 * 60 * 60_000
        /** Сколько звонит входящий, пока не станет пропущенным. */
        const val RING_MS = 45_000L
        /** Эфир дольше — считается закончившимся (ведущий пропал). */
        const val LIVE_MAX_MS = 4 * 60 * 60_000L
        /** Разговор без отметок дольше — считается оборвавшимся (телефон сел, приложение убили). */
        const val CALL_ALIVE_MS = 90_000L
        private val pushPool = java.util.concurrent.Executors.newFixedThreadPool(2) { r -> Thread(r, "push").apply { isDaemon = true } }
    }

    // ── Ответы ───────────────────────────────────────────────────────

    private fun json(o: Any, code: Int = 200, headers: Map<String, String> = emptyMap()) =
        Resp(code, headers, o.toString().toByteArray(Charsets.UTF_8), contentType = JSON)

    private fun error(code: Int, message: String) = json(JSONObject().put("error", message), code)
    private fun empty(code: Int = 204, headers: Map<String, String> = emptyMap()) = Resp(code, headers)

    private fun bodyJson(r: Req): JSONObject? =
        runCatching { JSONObject(String(r.body ?: ByteArray(0), Charsets.UTF_8)) }.getOrNull()

    // ── Вход ─────────────────────────────────────────────────────────

    /** Кто это: по токену доступа; null — не вошёл или токен истёк. */
    fun userByAccess(token: String?): Int? {
        val t = token?.removePrefix("Bearer ")?.trim()?.takeIf { it.isNotEmpty() } ?: return null
        val d = store.deviceByAccess(Crypto.sha256(t)) ?: return null
        if (d.accessUntil <= clock()) return null
        if (clock() - d.lastSeen > 60_000) store.saveDevice(d.copy(lastSeen = clock()))
        return d.userId
    }

    private fun isAdmin(userId: Int): Boolean = admins.isNotEmpty() && store.user(userId)?.login in admins

    /** Живой канал: кто и до какого момента действует токен (потом — закрыть кодом 4401). */
    fun realtimeSession(token: String?): Pair<Int, Long>? {
        val t = token?.removePrefix("Bearer ")?.trim()?.takeIf { it.isNotEmpty() } ?: return null
        val d = store.deviceByAccess(Crypto.sha256(t)) ?: return null
        return if (d.accessUntil > clock()) d.userId to d.accessUntil else null
    }

    fun now(): Long = clock()

    private fun deviceByAccess(r: Req): DeviceRow? {
        val t = r.header("Authorization")?.removePrefix("Bearer ")?.trim() ?: return null
        return store.deviceByAccess(Crypto.sha256(t))?.takeIf { it.accessUntil > clock() }
    }

    /** pushToken — у обновления тот же телефон: без него пуши пропадали бы каждые 15 минут. */
    private fun issue(user: UserRow, deviceId: String, name: String, platform: String, pushToken: String = ""): JSONObject {
        val access = Crypto.randomToken()
        val refresh = Crypto.randomToken()
        store.saveDevice(DeviceRow(deviceId, user.id, name.take(60).ifEmpty { "Телефон" }, platform.take(20), clock(), Crypto.sha256(refresh), Crypto.sha256(access), clock() + ACCESS_TTL, pushToken))
        return JSONObject().put("access", access).put("refresh", refresh).put("expiresIn", ACCESS_TTL / 1000)
            .put("deviceId", deviceId).put("user", userJson(user))
    }

    /** Не больше 10 неудачных входов за 15 минут на логин. */
    private fun tooManyFailures(login: String): Boolean {
        val (n, since) = failures[login] ?: return false
        if (clock() - since > 15 * 60_000) { failures.remove(login); return false }
        return n >= 10
    }

    private fun failed(login: String) {
        val now = clock()
        // Перебор случайных логинов не должен раздувать память: старые записи — вон
        if (failures.size > 10_000) failures.entries.removeIf { now - it.value.second > 15 * 60_000 }
        val (n, since) = failures[login] ?: (0 to now)
        failures[login] = (n + 1) to since
    }

    private fun auth(r: Req): Resp {
        val body = bodyJson(r) ?: JSONObject()
        val dev = body.optJSONObject("device")
        val devName = dev?.optString("name").orEmpty()
        val platform = dev?.optString("platform").orEmpty()
        return when (r.path) {
            "/v1/auth/register" -> {
                if (r.method != "POST") return error(405, "POST")
                val login = body.optString("login").trim().lowercase()
                val password = body.optString("password")
                val name = body.optString("name").trim().take(MAX_TITLE).ifEmpty { login }
                if (!LOGIN.matches(login)) return error(400, "Логин: 3–32 знака, латиница, цифры, точка, подчёркивание")
                if (password.length < 6) return error(400, "Пароль не короче 6 знаков")
                // Логины модераторов (ADMINS) занять нельзя: иначе тот, кто успел, стал бы модератором
                if (login in admins) return error(409, "Логин занят")
                val salt = Crypto.newSalt()
                val user = store.createUser(login, name, (login.hashCode() and 0xffff) / 65535f, Crypto.hashPassword(password, salt), salt, clock())
                    ?: return error(409, "Логин занят")
                json(issue(user, "d" + Crypto.randomToken(9), devName, platform), 201)
            }
            "/v1/auth/login" -> {
                val login = body.optString("login").trim().lowercase()
                if (tooManyFailures(login)) return json(JSONObject().put("error", "Слишком много попыток"), 429, mapOf("Retry-After" to "900"))
                val user = store.userByLogin(login)
                if (user == null || !Crypto.checkPassword(body.optString("password"), user.salt, user.passHash)) {
                    failed(login)
                    return error(401, "Неверный логин или пароль")
                }
                if (user.banned) return error(403, "Аккаунт заблокирован модератором")
                // Двухфакторный вход: пароль верный — нужен ещё код из приложения-аутентификатора
                // (или резервный). Без кода — 401 с twoFactor: true, телефон спросит код.
                val tf = twoFactorOf(user.id)
                if (tf.enabled) {
                    val code = body.optString("code").trim()
                    if (code.isEmpty()) return json(JSONObject().put("error", "Нужен код из приложения-аутентификатора").put("twoFactor", true), 401)
                    if (!passSecondFactor(user.id, tf, code)) {
                        failed(login)
                        return json(JSONObject().put("error", "Код не подходит").put("twoFactor", true), 401)
                    }
                }
                failures.remove(login)
                json(issue(user, "d" + Crypto.randomToken(9), devName, platform))
            }
            "/v1/auth/refresh" -> {
                val d = store.deviceByRefresh(Crypto.sha256(body.optString("refresh"))) ?: return error(401, "Сессия закрыта")
                val user = store.user(d.userId)?.takeIf { !it.banned } ?: return error(401, "Нет такого человека")
                // Новый токен обновления, старый больше не действует
                json(issue(user, d.id, d.name, d.platform, d.pushToken))
            }
            "/v1/auth/logout" -> {
                deviceByAccess(r)?.let { store.deleteDevice(it.id) }
                empty()
            }
            else -> error(404, "Не найдено")
        }
    }

    // ── Люди ─────────────────────────────────────────────────────────

    /** Человек для того, кто смотрит (viewer): с подпиской и счётчиками. */
    fun userJson(u: UserRow, viewer: Int = 0): JSONObject {
        val profile = runCatching { JSONObject(u.profile.ifEmpty { "{}" }) }.getOrDefault(JSONObject())
        val o = JSONObject().put("id", u.id).put("login", u.login).put("handle", u.login).put("name", u.name)
            .put("hue", u.hue.toDouble()).put("bio", profile.optString("bio")).put("city", profile.optString("city"))
            .put("publicKey", u.publicKey).put("closed", u.closed)
            .put("followers", store.followers(u.id).size).put("following", store.following(u.id).size)
        if (viewer > 0) {
            val f = store.follow(viewer, u.id)
            val state = when {
                viewer == u.id -> "self"
                f == null -> "none"
                f.accepted -> "following"
                else -> "requested"
            }
            o.put("followState", state).put("followsMe", store.follow(u.id, viewer)?.accepted == true)
        }
        return o
    }

    /** Комментарий виден: свой, или автор не заблокирован (в любую сторону) и не забанен. */
    private fun visibleComment(viewer: Int, c: CommentRow): Boolean =
        c.author == viewer || (!store.blockedEither(viewer, c.author) && store.user(c.author)?.banned == false)

    /** Видит ли viewer записи и истории автора: свой, открытый профиль или подписан. */
    private fun canSee(viewer: Int, author: Int): Boolean {
        if (viewer == author) return true
        val u = store.user(author) ?: return false
        if (u.banned || store.blockedEither(viewer, author)) return false
        return !u.closed || store.follow(viewer, author)?.accepted == true
    }

    private fun authorInfo(id: Int): JSONObject? = store.user(id)?.let { u ->
        // closed — закрытый профиль: его записи нельзя переслать целиком другим
        JSONObject().put("id", u.id).put("name", u.name).put("handle", u.login).put("hue", u.hue.toDouble()).put("closed", u.closed)
    }

    // ── Маршруты ─────────────────────────────────────────────────────

    fun handle(r: Req): Resp = try {
        route(r)
    } catch (e: Exception) {
        error(500, "Ошибка сервера")
    }

    private fun route(r: Req): Resp {
        val path = r.path.trimEnd('/').ifEmpty { "/" }
        if (path == "/health") return json(JSONObject().put("ok", true))
        // Модерация в браузере: страница сама входит через API (только логины из ADMINS)
        if (path == "/admin" && r.method == "GET") {
            return Resp(200, mapOf("Cache-Control" to "no-store", "X-Frame-Options" to "DENY"), AdminPage.HTML.toByteArray(), contentType = "text/html; charset=utf-8")
        }
        // Веб-версия: «/» и её файлы «/web/…»
        WebApp.serve(r.method, path)?.let { return it }
        if (path.startsWith("/v1/auth/")) return auth(Req(r.method, path, r.query, mapOf("Authorization" to (r.header("Authorization") ?: "")), r.body))
        if (r.method == "OPTIONS" && path == "/v1/uploads") {
            return empty(204, mapOf("Tus-Version" to TUS, "Tus-Max-Size" to MAX_UPLOAD.toString(), "Tus-Extension" to "creation,termination"))
        }
        val me = userByAccess(r.header("Authorization")) ?: return error(401, "Нужен вход")
        val p = path.trim('/').split('/')
        return when {
            path == "/v1/me" && r.method == "DELETE" -> deleteMe(me, r)
            path == "/v1/me/password" && r.method == "PUT" -> {
                val u = store.user(me) ?: return error(404, "Нет")
                val body = bodyJson(r) ?: return error(400, "Нужен JSON")
                if (tooManyFailures("pw:$me")) return json(JSONObject().put("error", "Слишком много попыток"), 429, mapOf("Retry-After" to "900"))
                if (!Crypto.checkPassword(body.optString("current"), u.salt, u.passHash)) {
                    failed("pw:$me")
                    return error(403, "Пароль не подходит")
                }
                val next = body.optString("new")
                if (next.length < 6) return error(400, "Пароль не короче 6 знаков")
                val salt = Crypto.newSalt()
                store.updatePassword(me, Crypto.hashPassword(next, salt), salt)
                // Другие устройства выходят: пароль сменили — старые входы больше не действуют
                val current = deviceByAccess(r)?.id
                store.devices(me).filter { it.id != current }.forEach { store.deleteDevice(it.id) }
                hub.kick(me)
                empty()
            }
            path == "/v1/me" -> me(r, me)
            path.startsWith("/v1/me/2fa") -> twoFactor(me, r)
            path == "/v1/me/scheduled" && r.method == "GET" ->
                json(JSONObject().put("items", JSONArray(store.scheduledPosts(me).map { postJson(it, false, me) })))
            path == "/v1/me/key" && r.method == "PUT" -> {
                val key = bodyJson(r)?.optString("publicKey").orEmpty()
                if (key.length !in 40..200) return error(400, "Ключ")
                store.user(me)?.let { store.updateUser(it.copy(publicKey = key)) }
                empty()
            }
            path == "/v1/devices" && r.method == "GET" -> {
                val current = deviceByAccess(r)?.id
                json(JSONObject().put("items", JSONArray(store.devices(me).sortedByDescending { it.lastSeen }.map { d ->
                    JSONObject().put("id", d.id).put("name", d.name).put("platform", d.platform).put("lastSeen", d.lastSeen).put("current", d.id == current)
                })))
            }
            path == "/v1/devices/revoke-others" && r.method == "POST" -> {
                val current = deviceByAccess(r)?.id
                store.devices(me).filter { it.id != current }.forEach { store.deleteDevice(it.id) }
                hub.kick(me)
                empty()
            }
            p.size == 3 && p[1] == "devices" && r.method == "DELETE" -> {
                val d = store.device(p[2])
                if (d == null || d.userId != me || d.id == deviceByAccess(r)?.id) return error(404, "Нет такого устройства")
                store.deleteDevice(d.id)
                hub.kick(me)
                empty()
            }
            path == "/v1/users" && r.method == "GET" -> {
                val q = r.query["q"].orEmpty().trim().lowercase()
                if (q.length < 2) return json(JSONObject().put("items", JSONArray()))
                val found = store.searchUsers(q, 40).filter { !it.banned && !store.blockedEither(me, it.id) }.take(20)
                json(JSONObject().put("items", JSONArray(found.map { userJson(it, me) })))
            }
            p.size == 3 && p[1] == "users" && r.method == "GET" -> {
                val u = p[2].toIntOrNull()?.let(store::user)?.takeIf { !it.banned && !store.blockedEither(me, it.id) } ?: return error(404, "Нет такого человека")
                json(userJson(u, me))
            }
            p.size == 4 && p[1] == "users" && p[3] == "follow" -> follow(me, p[2].toIntOrNull(), r.method)
            path == "/v1/me/following" && r.method == "GET" -> people(store.following(me), me)
            path == "/v1/me/followers" && r.method == "GET" -> people(store.followers(me), me)
            path == "/v1/me/requests" && r.method == "GET" -> people(store.followers(me, accepted = false), me)
            path == "/v1/me/sent" && r.method == "GET" -> people(store.following(me, accepted = false), me)
            p.size == 4 && p[1] == "me" && p[2] == "requests" && r.method == "DELETE" -> {
                val from = p[3].toIntOrNull() ?: return error(404, "Нет")
                if (store.follow(from, me)?.accepted == false) store.removeFollow(from, me)
                empty()
            }
            p.size == 5 && p[1] == "me" && p[2] == "requests" && p[4] == "accept" && r.method == "POST" -> {
                val from = p[3].toIntOrNull() ?: return error(404, "Нет")
                val f = store.follow(from, me) ?: return error(404, "Нет такой заявки")
                if (!f.accepted) {
                    store.saveFollow(f.copy(accepted = true))
                    event(from, JSONObject().put("type", "follow").put("user", me).put("state", "accepted"))
                    notify(from, me, mapOf("type" to "request_accepted"))
                }
                empty()
            }
            p.size == 4 && p[1] == "me" && p[2] == "followers" && r.method == "DELETE" -> {
                p[3].toIntOrNull()?.let { store.removeFollow(it, me); leaveFriendsLives(me, it) }
                empty()
            }
            path == "/v1/me/close-friends" && r.method == "PUT" -> {
                val arr = bodyJson(r)?.optJSONArray("ids") ?: return error(400, "Нужен ids")
                store.setCloseFriends(me, (0 until arr.length()).map { arr.optInt(it) }.filter { it > 0 && it != me }.distinct().take(500))
                empty()
            }
            p.size == 4 && p[1] == "users" && p[3] == "block" -> block(me, p[2].toIntOrNull(), r.method)
            path == "/v1/me/blocked" && r.method == "GET" -> json(JSONObject().put("ids", JSONArray(store.blockedBy(me).toList())))
            path == "/v1/reports" && r.method == "POST" -> idempotent(me, r) { createReport(me, r) }
            path == "/v1/admin/reports" && r.method == "GET" -> {
                if (!isAdmin(me)) return error(403, "Только модераторам")
                adminReports(r.query["status"]?.takeIf { it != "all" } ?: if (r.query["status"] == "all") null else "open")
            }
            p.size == 4 && p[1] == "admin" && p[2] == "reports" && r.method == "POST" -> {
                if (!isAdmin(me)) return error(403, "Только модераторам")
                resolveReport(p[3].toLongOrNull() ?: return error(404, "Нет"), bodyJson(r)?.optString("action").orEmpty())
            }
            path == "/v1/me/close-friends" && r.method == "GET" -> json(JSONObject().put("ids", JSONArray(store.closeFriends(me).toList())))
            path == "/v1/devices/current/push" && r.method == "PUT" -> {
                val d = deviceByAccess(r) ?: return error(401, "Нужен вход")
                val token = bodyJson(r)?.optString("token").orEmpty().take(4096)
                // Один телефон — у одного человека: токен с другого аккаунта отсюда же снимается
                if (token.isNotEmpty()) store.clearPushToken(token)
                store.saveDevice(d.copy(pushToken = token))
                empty()
            }
            path == "/v1/feed" && r.method == "GET" -> page(me, PageKind.Feed, r)
            path == "/v1/explore" && r.method == "GET" -> page(me, PageKind.Explore, r)
            p.size == 4 && p[1] == "users" && p[3] == "posts" && r.method == "GET" -> {
                val author = p[2].toIntOrNull() ?: return error(404, "Нет")
                if (!canSee(me, author)) return error(403, "Закрытый профиль")
                page(me, PageKind.Author(author), r)
            }
            p.size == 4 && p[1] == "posts" && p[3] == "notes" -> {
                val postId = p[2].toLongOrNull() ?: return error(404, "Нет такой записи")
                when (r.method) {
                    "GET" -> listNotes(me, postId)
                    "POST" -> addNote(me, postId, r)
                    else -> error(405, "Метод не поддерживается")
                }
            }
            p.size == 3 && p[1] == "notes" && r.method == "DELETE" -> deleteNote(me, p[2].toLongOrNull() ?: 0)
            p.size == 4 && p[1] == "notes" && p[3] == "rating" -> rateNote(me, p[2].toLongOrNull() ?: 0, r)
            p.size == 4 && p[1] == "posts" && p[3] == "comments" -> {
                val post = p[2].toLongOrNull()?.let(store::post) ?: return error(404, "Нет такой записи")
                if (!canSeePost(me, post)) return error(403, "Закрытый профиль")
                if (r.method == "POST") idempotent(me, r) { addComment(me, post, r) } else commentPage(me, post, r)
            }
            p.size == 3 && p[1] == "comments" && r.method == "DELETE" -> {
                val c = p[2].toLongOrNull()?.let(store::comment) ?: return error(404, "Нет такого комментария")
                val post = store.post(c.postId)
                // Удалить может автор комментария, автор записи и владелец сообщества
                val owner = post?.community?.takeIf { it != 0 }?.let(store::community)?.owner
                if (c.author != me && post?.author != me && owner != me) return error(403, "Не ваш комментарий")
                // Файлы комментария (фото, видео, стикер) — вместе с ним
                purgeMedia(c.body)
                store.deleteComment(c.id)
                empty()
            }
            p.size == 4 && p[1] == "comments" && p[3] == "like" -> {
                val c = p[2].toLongOrNull()?.let(store::comment) ?: return error(404, "Нет такого комментария")
                val post = store.post(c.postId) ?: return error(404, "Нет такой записи")
                if (!canSeePost(me, post)) return error(403, "Закрытый профиль")
                when (r.method) {
                    "PUT" -> store.setCommentLike(c.id, me, true)
                    "DELETE" -> store.setCommentLike(c.id, me, false)
                    else -> return error(405, "PUT или DELETE")
                }
                empty()
            }
            path == "/v1/stories" && r.method == "GET" -> stories(me)
            path == "/v1/stories" && r.method == "POST" -> idempotent(me, r) { createStory(me, r) }
            p.size == 3 && p[1] == "stories" && r.method == "DELETE" -> {
                val st = p[2].toLongOrNull()?.let(store::story) ?: return error(404, "Нет такой истории")
                if (st.author != me) return error(403, "Не ваша история")
                store.deleteStory(st.id)
                empty()
            }
            p.size == 4 && p[1] == "stories" && p[3] == "view" && r.method == "POST" -> {
                val st = p[2].toLongOrNull()?.let(store::story) ?: return error(404, "Нет такой истории")
                if (!storyVisible(me, st)) return error(403, "Не видно")
                if (st.author != me) {
                    val liked = bodyJson(r)?.optBoolean("liked") ?: false
                    store.saveStoryView(StoryViewRow(st.id, me, clock(), liked))
                }
                empty()
            }
            path == "/v1/posts" && r.method == "POST" -> idempotent(me, r) { createPost(me, r) }
            // Одна запись — для ссылки на неё (веб-версия, «открыть по ссылке»)
            p.size == 3 && p[1] == "posts" && r.method == "GET" -> {
                val post = p[2].toLongOrNull()?.let(store::post) ?: return error(404, "Нет такой записи")
                if (post.kind == "scheduled" && post.author != me) return error(404, "Нет такой записи")
                if (!canSeePost(me, post)) return error(403, "Закрытый профиль")
                json(postJson(post, store.likedBy(me, listOf(post.id)).isNotEmpty(), me, store.commentCounts(listOf(post.id))[post.id] ?: 0))
            }
            p.size == 3 && p[1] == "posts" && r.method == "PATCH" -> {
                val post = p[2].toLongOrNull()?.let(store::post) ?: return error(404, "Нет такой записи")
                if (post.author != me) return error(403, "Не ваша запись")
                val body = bodyJson(r) ?: return error(400, "Нужен JSON")
                // Отложенная: новое время или «опубликовать сейчас» (publishAt в прошлом или 0)
                if (body.has("publishAt") && post.kind == "scheduled") {
                    val at = body.optLong("publishAt", 0)
                    when {
                        at <= clock() -> publish(post.copy(created = clock()))
                        at > clock() + MAX_SCHEDULE -> return error(422, "Отложить можно не больше чем на 60 дней")
                        else -> store.setPostSchedule(post.id, "scheduled", at)
                    }
                }
                if (body.has("commentsOff")) store.setCommentsOff(post.id, body.optBoolean("commentsOff"))
                if (body.has("text")) {
                    val text = body.optString("text")
                    if (text.length > MAX_TEXT) return error(400, "Текст длиннее $MAX_TEXT знаков")
                    val o = runCatching { JSONObject(post.body) }.getOrDefault(JSONObject())
                    // У PRISM текст — подпись (caption)
                    o.put(if (post.kind == "prism") "caption" else "text", text).put("editedAt", clock())
                    // keep — номера вложений, что остались, в новом порядке (первое — обложка);
                    // убрать и переставить можно, добавить — нет
                    val keep = body.optJSONArray("keep")
                    val media = o.optJSONArray("media")
                    if (keep != null && media != null) {
                        val order = (0 until keep.length()).map { keep.optString(it) }.distinct()
                        val byId = (0 until media.length()).mapNotNull { media.optJSONObject(it) }.associateBy { it.optString("id") }
                        val kept = JSONArray()
                        order.forEach { id -> byId[id]?.let(kept::put) }
                        byId.filterKeys { it !in order }.values.forEach { a ->
                            purgeMedia(JSONObject().put("media", JSONArray().put(a)).toString())
                        }
                        o.put("media", kept)
                    }
                    // captions — подписи к фото: { номер вложения: текст }; пустая — без подписи
                    val captions = body.optJSONObject("captions")
                    val now = o.optJSONArray("media")
                    if (captions != null && now != null) {
                        for (i in 0 until now.length()) {
                            val a = now.optJSONObject(i) ?: continue
                            val id = a.optString("id")
                            if (!captions.has(id)) continue
                            val c = captions.optString(id).trim().take(MAX_CAPTION)
                            if (c.isEmpty()) a.remove("caption") else a.put("caption", c)
                        }
                    }
                    store.updatePostBody(post.id, o.toString())
                }
                empty()
            }
            p.size == 3 && p[1] == "posts" && r.method == "DELETE" -> {
                val post = p[2].toLongOrNull()?.let(store::post) ?: return error(404, "Нет такой записи")
                // Свою — автор; в сообществе — ещё и его владелец
                val owner = post.community.takeIf { it != 0 }?.let(store::community)?.owner
                if (post.author != me && owner != me) return error(403, "Не ваша запись")
                purgeMedia(post.body)
                store.deletePost(post.id)
                empty()
            }
            path == "/v1/prisms" && r.method == "GET" -> prismPage(me, r)
            path == "/v1/prisms" && r.method == "POST" -> idempotent(me, r) { createPrism(me, r) }
            path == "/v1/communities" && r.method == "GET" -> {
                val q = r.query["q"]?.trim()?.lowercase()?.takeIf { it.isNotEmpty() }
                val topic = r.query["topic"]?.takeIf { it.isNotEmpty() }
                json(JSONObject().put("items", JSONArray(store.communities(q, topic, 60).filter { communityVisible(me, it) }.take(40).map { communityJson(it, me) })))
            }
            path == "/v1/communities" && r.method == "POST" -> idempotent(me, r) { createCommunity(me, r) }
            path == "/v1/me/communities" && r.method == "GET" ->
                json(JSONObject().put("items", JSONArray(store.communitiesOf(me).filter { communityVisible(me, it) }.map { communityJson(it, me) })))
            p.size == 3 && p[1] == "communities" -> {
                val c = p[2].toIntOrNull()?.let(store::community)?.takeIf { communityVisible(me, it) } ?: return error(404, "Нет такой группы")
                when (r.method) {
                    "GET" -> json(communityJson(c, me))
                    "PATCH" -> updateCommunity(me, c, r)
                    "DELETE" -> {
                        if (c.owner != me) return error(403, "Не ваша группа")
                        purgeCommunity(c)
                        empty()
                    }
                    else -> error(405, "GET, PATCH или DELETE")
                }
            }
            p.size == 4 && p[1] == "communities" && p[3] == "join" -> {
                val c = p[2].toIntOrNull()?.let(store::community)?.takeIf { communityVisible(me, it) } ?: return error(404, "Нет такой группы")
                when (r.method) {
                    "PUT" -> store.setMember(c.id, me, true, clock())
                    "DELETE" -> {
                        if (c.owner == me) return error(400, "Создатель не может выйти — только удалить группу")
                        store.setMember(c.id, me, false, clock())
                    }
                    else -> return error(405, "PUT или DELETE")
                }
                json(communityJson(c, me))
            }
            // Живой чат сообщества: docs/API.md → «Живой чат»
            p.size == 4 && p[1] == "communities" && p[3] == "chat" -> {
                val c = p[2].toIntOrNull()?.let(store::community)?.takeIf { communityVisible(me, it) } ?: return error(404, "Нет такой группы")
                when (r.method) {
                    "GET" -> communityChat(me, c, r)
                    "POST" -> idempotent(me, r) { sayInCommunity(me, c, r) }
                    else -> error(405, "GET или POST")
                }
            }
            p.size == 5 && p[1] == "communities" && p[3] == "chat" && r.method == "DELETE" -> {
                val c = p[2].toIntOrNull()?.let(store::community) ?: return error(404, "Нет такой группы")
                val m = p[4].toLongOrNull()?.let(store::communityMessage)?.takeIf { it.community == c.id } ?: return error(404, "Нет такого сообщения")
                // Своё — автор; любое — создатель группы
                if (m.author != me && c.owner != me) return error(403, "Не ваше сообщение")
                store.deleteCommunityMessage(m.id)
                broadcastCommunity(c.id, JSONObject().put("type", "community_chat").put("community", c.id).put("deleted", m.id))
                empty()
            }
            p.size == 4 && p[1] == "communities" && p[3] == "posts" -> {
                val c = p[2].toIntOrNull()?.let(store::community)?.takeIf { communityVisible(me, it) } ?: return error(404, "Нет такой группы")
                if (r.method == "POST") idempotent(me, r) { createPost(me, r, c) } else communityPage(me, c, r)
            }
            path == "/v1/me/highlights" && r.method == "PUT" -> saveHighlights(me, r)
            p.size == 4 && p[1] == "users" && p[3] == "highlights" && r.method == "GET" -> {
                val owner = p[2].toIntOrNull() ?: return error(404, "Нет")
                if (!canSee(me, owner)) return error(403, "Закрытый профиль")
                highlightsOf(me, owner)
            }
            // Чек-ин со свидетелем: docs/API.md → «Вместе с»
            path == "/v1/me/witness" && r.method == "GET" -> witnessRequests(me)
            path == "/v1/views" && r.method == "POST" -> recordViews(me, r)
            path == "/v1/me/stats" && r.method == "GET" -> authorStats(me, r)
            path == "/v1/moments" && r.method == "GET" -> moments(me)
            path == "/v1/me/moment" && r.method == "PUT" -> setMoment(me, r)
            path == "/v1/me/moment" && r.method == "DELETE" -> { store.clearMoment(me); empty() }
            path == "/v1/me/series" && r.method == "GET" -> json(JSONObject().put("items", JSONArray(mySeries(me))))
            p.size == 3 && p[1] == "series" && r.method == "GET" -> seriesPage(me, p[2].toLongOrNull())
            p.size == 4 && p[1] == "series" && p[3] == "follow" -> followSeries(me, p[2].toLongOrNull(), r.method)
            path == "/v1/capsules" && r.method == "GET" ->
                json(JSONObject().put("items", JSONArray(store.capsulesOf(me).map { capsuleJson(it, me) })))
            path == "/v1/capsules" && r.method == "POST" -> idempotent(me, r) { createCapsule(me, r) }
            p.size == 3 && p[1] == "capsules" && r.method == "DELETE" -> {
                val c = p[2].toLongOrNull()?.let(store::capsule) ?: return error(404, "Нет такой капсулы")
                // Автор — в любой момент; получатель — только открытую (запечатанную ему не видно)
                if (c.author != me && !(c.recipient == me && c.opened > 0)) return error(403, "Не ваша капсула")
                store.deleteCapsule(c.id)
                empty()
            }
            p.size == 4 && p[1] == "posts" && p[3] == "witness" -> witness(me, p[2].toLongOrNull(), r.method)
            p.size == 4 && p[1] == "posts" && p[3] == "like" -> {
                val id = p[2].toLongOrNull() ?: return error(404, "Нет")
                val post = store.post(id) ?: return error(404, "Нет такой записи")
                if (!canSeePost(me, post)) return error(403, "Закрытый профиль")
                when (r.method) {
                    "PUT" -> store.setLike(id, me, true)
                    "DELETE" -> store.setLike(id, me, false)
                    else -> return error(405, "PUT или DELETE")
                }
                empty()
            }
            path == "/v1/calls" && r.method == "POST" -> startCall(me, r)
            path == "/v1/calls/ringing" && r.method == "GET" -> ringingCalls(me)
            p.size == 4 && p[1] == "calls" && r.method == "POST" -> callAction(me, p[2].toLongOrNull(), p[3])
            path == "/v1/lives" && r.method == "GET" -> lives(me)
            path == "/v1/lives" && r.method == "POST" -> startLive(me, r)
            p.size == 3 && p[1] == "lives" && r.method == "DELETE" -> endLive(me, p[2].toLongOrNull())
            p.size == 4 && p[1] == "lives" && r.method == "POST" -> liveAction(me, p[2].toLongOrNull(), p[3], r)
            path == "/v1/chats" && r.method == "GET" -> myChats(me)
            path == "/v1/chats" && r.method == "POST" -> idempotent(me, r) { createGroup(me, r) }
            path == "/v1/chats/direct" && r.method == "POST" -> direct(me, r)
            // «Личное» — переписка с самим собой: одна на человека, видна со всех его телефонов
            path == "/v1/chats/self" && r.method == "POST" -> json(chatJson(selfChat(me), me))
            path == "/v1/chats/self/messages" && r.method == "DELETE" -> {
                val c = selfChat(me)
                store.clearMessages(c.id)
                hub.send(me, JSONObject().put("type", "chat_cleared").put("chat", c.id).toString())
                empty()
            }
            p.size == 5 && p[1] == "chats" && p[2] == "self" && p[3] == "messages" && r.method == "DELETE" -> {
                val c = selfChat(me)
                val sentAt = p[4].toLongOrNull() ?: return error(404, "Нет")
                store.messageAt(c.id, me, sentAt)?.let { m ->
                    store.deleteMessage(m.id)
                    hub.send(me, JSONObject().put("type", "message_deleted").put("chat", c.id).put("sentAt", sentAt).toString())
                }
                empty()
            }
            p.size == 3 && p[1] == "chats" && r.method == "PATCH" -> renameGroup(me, p[2].toIntOrNull(), r)
            p.size == 5 && p[1] == "chats" && (p[3] == "members" || p[3] == "admins") ->
                membership(me, p[2].toIntOrNull(), p[3], p[4].toIntOrNull(), r.method)
            p.size == 4 && p[1] == "chats" && p[3] == "messages" -> {
                val chat = (if (p[2] == "self") selfChat(me).id else p[2].toIntOrNull()) ?: return error(404, "Нет")
                if (r.method == "POST") idempotent(me, r) { sendMessage(me, chat, r) } else chatPage(me, chat, r)
            }
            p.size == 4 && p[1] == "chats" && p[3] == "read" && r.method == "POST" -> {
                read(me, p[2].toIntOrNull() ?: return error(404, "Нет"), bodyJson(r)?.optLong("upTo") ?: 0)
                empty()
            }
            p.size == 4 && p[1] == "chats" && p[3] == "accept" && r.method == "POST" -> {
                val chat = p[2].toIntOrNull() ?: return error(404, "Нет")
                val m = store.members(chat).firstOrNull { it.userId == me } ?: return error(404, "Нет такой переписки")
                store.saveMember(m.copy(accepted = true))
                empty()
            }
            path == "/v1/uploads" && r.method == "POST" -> createUpload(me, r)
            p.size == 3 && p[1] == "uploads" -> upload(me, p[2], r)
            else -> error(404, "Не найдено")
        }
    }

    /** Повтор с тем же Idempotency-Key — тот же ответ, без второго действия. */
    private fun idempotent(me: Int, r: Req, block: () -> Resp): Resp {
        val key = r.header("Idempotency-Key")?.take(80) ?: return block()
        synchronized(lock) {
            store.idem(me, key)?.let { return Resp(if (it.status == 201) 200 else it.status, body = it.body.toByteArray(), contentType = JSON) }
            val resp = block()
            if (resp.code in 200..299) store.saveIdem(me, key, IdemRow(resp.code, resp.text), clock())
            return resp
        }
    }

    // ── Профиль ──────────────────────────────────────────────────────

    private fun me(r: Req, me: Int): Resp {
        val u = store.user(me) ?: return error(404, "Нет")
        return when (r.method) {
            "GET" -> if (u.profile.isEmpty()) error(404, "Профиль ещё не сохраняли")
            else json(JSONObject(u.profile).put("updatedAt", u.profileUpdated).put("id", u.id).put("login", u.login))
            "PUT" -> {
                val body = bodyJson(r) ?: return error(400, "Нужен JSON")
                if ((r.body?.size ?: 0) > 64 * 1024) return error(413, "Слишком большой профиль")
                val now = clock()
                val name = body.optString("name").trim().take(MAX_TITLE).ifEmpty { u.name }
                body.remove("id"); body.remove("login"); body.remove("updatedAt")
                val closed = body.optJSONObject("privacy")?.optBoolean("closedProfile", u.closed) ?: u.closed
                store.updateUser(u.copy(name = name, profile = body.toString(), profileUpdated = now, closed = closed))
                // Профиль открыли — все ждущие заявки принимаются
                if (u.closed && !closed) store.followers(me, accepted = false).forEach { from ->
                    store.saveFollow(FollowRow(from, me, true, now))
                    event(from, JSONObject().put("type", "follow").put("user", me).put("state", "accepted"))
                }
                json(body.put("updatedAt", now).put("id", u.id).put("login", u.login))
            }
            else -> error(405, "GET или PUT")
        }
    }

    // ── Отложенные записи ────────────────────────────────────────────

    /**
     * Выпустить всё, чему пора (зовёт таймер в Main.kt раз в 15 секунд).
     * Ответ — номера вышедших записей.
     */
    fun publishDue(): List<Long> = store.duePosts(clock(), 100).map { publish(it); it.id }

    /** Запись выходит: видна всем, кому видна автор; время — момент выхода. */
    private fun publish(row: PostRow) {
        store.setPostSchedule(row.id, "post", row.created)
        // Отмеченным «вместе с» — пуш только теперь, когда запись видна
        val o = runCatching { JSONObject(row.body) }.getOrNull()
        val c = o?.optJSONObject("checkIn")
        ids(c?.optJSONArray("with")).forEach { id ->
            notify(id, row.author, mapOf("type" to "witness", "postId" to row.id.toString(), "body" to "${c?.optString("emoji").orEmpty()} ${c?.optString("title").orEmpty()}".trim().take(120)))
        }
        // Ждущим серию — новая часть вышла (запись уже не «отложенная»)
        notifySeries(row.copy(kind = "post"))
        // Автору — на все телефоны: запись вышла
        event(row.author, JSONObject().put("type", "published").put("post", row.id))
        notify(row.author, row.author, mapOf("type" to "published", "postId" to row.id.toString(), "body" to o?.optString("text").orEmpty().take(120)))
    }

    // ── Двухфакторный вход (docs/API.md → «Двухфакторный вход») ──────

    /**
     * Настройки второго фактора: secret — секрет TOTP (base32), pending —
     * выданный, но ещё не подтверждённый кодом; lastStep — шаг последнего
     * принятого кода (тот же код второй раз не пройдёт); recovery — SHA-256
     * одноразовых резервных кодов.
     */
    private data class TwoFactor(
        val enabled: Boolean = false,
        val secret: String = "",
        val pending: String = "",
        val lastStep: Long = 0,
        val recovery: List<String> = emptyList(),
    ) {
        fun json(): String = JSONObject().put("enabled", enabled).put("secret", secret).put("pending", pending)
            .put("lastStep", lastStep).put("recovery", JSONArray(recovery)).toString()
    }

    private fun twoFactorOf(userId: Int): TwoFactor {
        val o = runCatching { JSONObject(store.twoFactor(userId)) }.getOrNull() ?: return TwoFactor()
        val rec = o.optJSONArray("recovery")
        return TwoFactor(
            o.optBoolean("enabled"), o.optString("secret"), o.optString("pending"), o.optLong("lastStep"),
            if (rec == null) emptyList() else (0 until rec.length()).map { rec.optString(it) },
        )
    }

    /** «abcd-efgh», «ABCD EFGH» — один и тот же резервный код. */
    private fun recoveryKey(code: String) = Crypto.sha256(code.lowercase().filter { it.isLetterOrDigit() })

    /**
     * Код при входе или выключении: из приложения-аутентификатора или
     * резервный (тогда он сгорает). Принятый код запоминается.
     */
    private fun passSecondFactor(userId: Int, tf: TwoFactor, code: String): Boolean {
        val step = Crypto.totpStep(code, tf.secret, clock(), tf.lastStep)
        if (step != null) {
            store.setTwoFactor(userId, tf.copy(lastStep = step).json())
            return true
        }
        val key = recoveryKey(code)
        if (code.count { it.isLetterOrDigit() } == RECOVERY_LEN && key in tf.recovery) {
            store.setTwoFactor(userId, tf.copy(recovery = tf.recovery - key).json())
            return true
        }
        return false
    }

    /** Десять новых резервных кодов: «abcd-efgh». Хранятся только хеши. */
    private fun newRecoveryCodes(): List<String> = List(10) {
        Crypto.base32(Crypto.randomBytes(5)).lowercase().take(RECOVERY_LEN).chunked(4).joinToString("-")
    }

    private fun twoFactor(me: Int, r: Req): Resp {
        val u = store.user(me) ?: return error(404, "Нет")
        val tf = twoFactorOf(me)
        val body = if (r.method == "GET") JSONObject() else bodyJson(r) ?: return error(400, "Нужен JSON")
        fun passwordOk(): Resp? {
            if (tooManyFailures("pw:$me")) return json(JSONObject().put("error", "Слишком много попыток"), 429, mapOf("Retry-After" to "900"))
            if (!Crypto.checkPassword(body.optString("password"), u.salt, u.passHash)) {
                failed("pw:$me")
                return error(403, "Пароль не подходит")
            }
            return null
        }
        fun codeOk(): Resp? {
            if (tooManyFailures("2fa:$me")) return json(JSONObject().put("error", "Слишком много попыток"), 429, mapOf("Retry-After" to "900"))
            if (!passSecondFactor(me, twoFactorOf(me), body.optString("code"))) {
                failed("2fa:$me")
                return error(403, "Код не подходит")
            }
            failures.remove("2fa:$me")
            return null
        }
        return when (r.path to r.method) {
            "/v1/me/2fa" to "GET" -> json(JSONObject().put("enabled", tf.enabled).put("recoveryLeft", tf.recovery.size))
            // 1. Новый секрет — после пароля; включится, только когда придёт верный код
            "/v1/me/2fa/setup" to "POST" -> {
                if (tf.enabled) return error(409, "Двухфакторный вход уже включён")
                passwordOk()?.let { return it }
                val secret = Crypto.newTotpSecret()
                store.setTwoFactor(me, tf.copy(pending = secret).json())
                val uri = "otpauth://totp/Memory:${u.login}?secret=$secret&issuer=Memory&algorithm=SHA1&digits=6&period=30"
                json(JSONObject().put("secret", secret).put("uri", uri))
            }
            // 2. Код из приложения-аутентификатора — включаем и выдаём резервные коды (один раз)
            "/v1/me/2fa/enable" to "POST" -> {
                if (tf.enabled) return error(409, "Двухфакторный вход уже включён")
                if (tf.pending.isEmpty()) return error(409, "Сначала получите секрет: POST /v1/me/2fa/setup")
                if (tooManyFailures("2fa:$me")) return json(JSONObject().put("error", "Слишком много попыток"), 429, mapOf("Retry-After" to "900"))
                val step = Crypto.totpStep(body.optString("code"), tf.pending, clock(), 0)
                if (step == null) {
                    failed("2fa:$me")
                    return error(403, "Код не подходит — проверьте время на телефоне")
                }
                failures.remove("2fa:$me")
                val codes = newRecoveryCodes()
                store.setTwoFactor(me, TwoFactor(true, tf.pending, "", step, codes.map(::recoveryKey)).json())
                json(JSONObject().put("enabled", true).put("recovery", JSONArray(codes)))
            }
            // Выключить — пароль и код (или резервный)
            "/v1/me/2fa/disable" to "POST" -> {
                if (!tf.enabled) return empty()
                passwordOk()?.let { return it }
                codeOk()?.let { return it }
                store.setTwoFactor(me, TwoFactor().json())
                empty()
            }
            // Новые резервные коды взамен старых — пароль и код
            "/v1/me/2fa/recovery" to "POST" -> {
                if (!tf.enabled) return error(409, "Двухфакторный вход выключен")
                passwordOk()?.let { return it }
                codeOk()?.let { return it }
                val codes = newRecoveryCodes()
                store.setTwoFactor(me, twoFactorOf(me).copy(recovery = codes.map(::recoveryKey)).json())
                json(JSONObject().put("recovery", JSONArray(codes)))
            }
            else -> error(404, "Нет такого адреса")
        }
    }

    // ── Записи ───────────────────────────────────────────────────────

    private fun encodeCursor(at: Long, id: Long): String = Base64.getUrlEncoder().withoutPadding().encodeToString("$at:$id".toByteArray())

    private fun decodeCursor(s: String): Pair<Long, Long>? = runCatching {
        val raw = String(Base64.getUrlDecoder().decode(s))
        raw.substringBefore(':').toLong() to raw.substringAfter(':').toLong()
    }.getOrNull()

    /** Запись для того, кто смотрит: номер, автор, счётчики, «нравится ли мне». */
    /** Запись для того, кто смотрит: номер, автор, счётчики, «нравится ли мне», последние комментарии. */
    private fun postJson(row: PostRow, liked: Boolean, viewer: Int, comments: Int = 0): JSONObject {
        val o = runCatching { JSONObject(row.body) }.getOrDefault(JSONObject())
        val last = if (comments > 0) store.lastComments(row.id, 4).filter { visibleComment(viewer, it) }.takeLast(2) else emptyList()
        val likedComments = store.commentsLikedBy(viewer, last.map { it.id })
        o.put("id", row.id).put("author", row.author).put("createdAt", row.created).put("minutesAgo", 0)
            .put("likes", row.likes).put("liked", liked).put("commentsOff", row.commentsOff)
            .put("comments", comments).put("commentList", JSONArray(last.map { commentJson(it, it.id in likedComments) })).put("outboxKey", "")
        authorInfo(row.author)?.let { o.put("authorInfo", it) }
        // Отложенная: когда выйдет (видит только автор)
        if (row.kind == "scheduled") o.put("publishAt", row.created)
        // Серия: ждёт ли читатель продолжения
        o.optJSONObject("series")?.let { s ->
            val id = s.optLong("id")
            s.put("following", id > 0 && store.followedSeries(viewer, listOf(id)).isNotEmpty())
        }
        // Заметка читателей, которую уже показывают (лучшая по оценкам)
        if (row.kind == "post") shownNote(store.notesOf(row.id))?.let { o.put("note", noteJson(it, viewer, null, row)) }
        // Имена отмеченных «вместе с» — телефону, который их ещё не знает
        o.optJSONObject("checkIn")?.optJSONArray("with")?.let { w ->
            o.put("withInfo", JSONArray(ids(w).mapNotNull(::authorInfo)))
        }
        return o
    }

    /** Чья лента: друзья (и свои), «Интересное» или записи одного человека. */
    private sealed class PageKind {
        object Feed : PageKind()
        object Explore : PageKind()
        class Author(val id: Int) : PageKind()
    }

    private fun page(me: Int, kind: PageKind, r: Req): Resp {
        val limit = (r.query["limit"]?.toIntOrNull() ?: 20).coerceIn(1, 100)
        val after = r.query["cursor"]?.let(::decodeCursor)
        val mine = store.following(me) + me
        val rows = when (kind) {
            PageKind.Feed -> store.postsBy(mine, after?.first, after?.second, limit + 1)
            PageKind.Explore -> store.explore(mine, after?.first, after?.second, limit + 1)
            is PageKind.Author -> store.posts(kind.id, after?.first, after?.second, limit + 1)
        }
        // Курсор — по всем строкам; показываем только то, что можно видеть (бан, блокировки)
        val page = rows.take(limit)
        val chunk = page.filter { canSee(me, it.author) }
        val liked = store.likedBy(me, chunk.map { it.id })
        val counts = store.commentCounts(chunk.map { it.id })
        val next = if (rows.size > limit) page.last().let { encodeCursor(it.created, it.id) } else null
        val items = JSONArray(chunk.map { postJson(it, it.id in liked, me, counts[it.id] ?: 0) })
        return json(JSONObject().put("items", items).put("next", next ?: JSONObject.NULL))
    }

    /**
     * Вложения: загруженные (…/v1/uploads/<id>) — только свои и целиком;
     * стикеры и гифки клиент шлёт как есть — их не трогаем.
     */
    private fun cleanMedia(me: Int, arr: JSONArray?, max: Int): JSONArray? {
        val out = JSONArray()
        if (arr == null) return out
        for (i in 0 until minOf(arr.length(), max)) {
            val a = arr.optJSONObject(i) ?: continue
            val path = a.optString("path")
            if (path.contains("/v1/uploads/")) {
                val up = store.upload(path.substringAfter("/v1/uploads/").substringBefore('?')) ?: return null
                if (up.owner != me || up.offset != up.length) return null
                a.put("path", "/v1/uploads/" + up.id)
            }
            // Подпись к фото — короткая
            a.optString("caption").trim().take(MAX_CAPTION).let { if (it.isEmpty()) a.remove("caption") else a.put("caption", it) }
            out.put(a)
        }
        return out
    }

    private fun createPost(me: Int, r: Req, community: CommunityRow? = null): Resp {
        if (community != null) {
            if (!store.isMember(community.id, me)) return error(403, "Сначала вступите в группу")
            val onlyOwner = runCatching { JSONObject(community.body).optBoolean("onlyOwnerPosts") }.getOrDefault(false)
            if (onlyOwner && community.owner != me) return error(403, "Писать в группу может только создатель")
        }
        val body = bodyJson(r) ?: return error(400, "Нужен JSON")
        if (body.optString("text").length > MAX_TEXT) return error(400, "Текст длиннее $MAX_TEXT знаков")
        val media = cleanMedia(me, body.optJSONArray("media"), 10) ?: return error(422, "Загрузка не закончена")
        listOf("id", "author", "authorInfo", "withInfo", "likes", "liked", "comments", "commentList", "createdAt", "outboxKey", "commentsOff", "minutesAgo").forEach(body::remove)
        body.put("media", media)
        if (!body.has("text")) body.put("text", "")
        body.remove("editedAt")
        body.remove("community")
        // Отложенная запись: выйдет в publishAt (вид «scheduled», до тех пор её видит только автор).
        // Только в своей ленте и без чек-ина — чек-ин значит «сейчас»
        val publishAt = body.optLong("publishAt", 0)
        body.remove("publishAt")
        val scheduled = publishAt > clock()
        if (scheduled) {
            if (community != null) return error(422, "В группе отложить нельзя")
            if (body.optJSONObject("checkIn") != null) return error(422, "Чек-ин отложить нельзя — он про «сейчас»")
            if (publishAt > clock() + MAX_SCHEDULE) return error(422, "Отложить можно не больше чем на 60 дней")
        }
        // «Продолжение следует»: { id } — следующая часть своей серии, { title } — новая серия
        val series = if (community == null) seriesPart(me, body.optJSONObject("series")) else null
        body.remove("series")
        series?.let { body.put("series", it) }
        // «Вместе с»: только друзья, и только в своей ленте; подтверждения ставят сами свидетели
        val companions = body.optJSONObject("checkIn")?.let { c ->
            val ok = if (community == null) cleanCompanions(me, c.optJSONArray("with")) else emptyList()
            c.put("with", JSONArray(ok)).put("witnessed", JSONArray())
            ok
        }.orEmpty()
        var row = if (scheduled) store.createPost(me, publishAt, body.toString(), kind = "scheduled")
        else store.createPost(me, clock(), body.toString(), community = community?.id ?: 0)
        // Новая серия: её номер — номер первой части
        if (series != null && !series.has("id")) {
            series.put("id", row.id)
            store.updatePostBody(row.id, body.toString())
            row = store.post(row.id) ?: row
        }
        if (!scheduled) notifySeries(row)
        val c = body.optJSONObject("checkIn")
        for (id in companions.takeIf { !scheduled }.orEmpty()) {
            notify(id, me, mapOf("type" to "witness", "postId" to row.id.toString(), "body" to "${c?.optString("emoji").orEmpty()} ${c?.optString("title").orEmpty()}".trim().take(120)))
        }
        return json(postJson(row, false, me), 201)
    }

    /**
     * Кого можно отметить «вместе с»: друг (подписка в любую сторону принята),
     * не заблокирован, не забанен и видит записи автора — иначе не сможет подтвердить.
     */
    private fun cleanCompanions(me: Int, asked: JSONArray?): List<Int> {
        if (asked == null) return emptyList()
        return (0 until asked.length()).map { asked.optInt(it) }.filter { it > 0 && it != me }.distinct()
            .filter { id ->
                val u = store.user(id)
                u != null && !u.banned && !store.blockedEither(me, id) && canSee(id, me) &&
                    (store.follow(me, id)?.accepted == true || store.follow(id, me)?.accepted == true)
            }.take(MAX_WITH)
    }

    private fun ids(a: JSONArray?): List<Int> = if (a == null) emptyList() else (0 until a.length()).map { a.optInt(it) }.filter { it > 0 }

    /**
     * Подтвердить (POST) или снять (DELETE) себя в чужом чек-ине. Подтвердить
     * может только отмеченный; снять — и отмеченный («не со мной»), и уже
     * подтвердивший. Ответ — запись целиком.
     */
    private fun witness(me: Int, id: Long?, method: String): Resp {
        val post = id?.let(store::post) ?: return error(404, "Нет такой записи")
        if (!canSeePost(me, post)) return error(403, "Закрытый профиль")
        val o = runCatching { JSONObject(post.body) }.getOrDefault(JSONObject())
        val c = o.optJSONObject("checkIn") ?: return error(404, "В записи нет чек-ина")
        val with = ids(c.optJSONArray("with"))
        val witnessed = ids(c.optJSONArray("witnessed"))
        if (me !in with) return error(403, "Вас не отмечали")
        when (method) {
            "POST" -> if (me !in witnessed) {
                c.put("witnessed", JSONArray(witnessed + me))
                store.updatePostBody(post.id, o.toString())
                notify(post.author, me, mapOf("type" to "witnessed", "postId" to post.id.toString()))
                // Встреча подтверждена — капсулы между вами открываются
                openCapsules(post.author, me)
            }
            "DELETE" -> {
                c.put("with", JSONArray(with - me)).put("witnessed", JSONArray(witnessed - me))
                store.updatePostBody(post.id, o.toString())
            }
            else -> return error(405, "POST или DELETE")
        }
        val row = store.post(post.id) ?: return error(404, "Нет такой записи")
        return json(postJson(row, store.likedBy(me, listOf(row.id)).isNotEmpty(), me, store.commentCounts(listOf(row.id))[row.id] ?: 0))
    }

    // ── Заметки читателей ───────────────────────────────────────────

    /** Показывают, когда «полезно» не меньше NOTE_SHOW_MIN и вдвое больше, чем «бесполезно». */
    private fun shown(n: NoteRow) = n.helpful >= NOTE_SHOW_MIN && n.helpful >= 2 * n.unhelpful

    private fun shownNote(notes: List<NoteRow>): NoteRow? =
        notes.filter(::shown).maxWithOrNull(compareBy<NoteRow> { it.helpful - it.unhelpful }.thenBy { -it.id })

    /** Автор заметки не раскрывается никому, кроме него самого. */
    private fun noteJson(n: NoteRow, viewer: Int, rating: Boolean?, post: PostRow): JSONObject = JSONObject()
        .put("id", n.id).put("postId", n.postId).put("text", n.text).put("source", n.source).put("createdAt", n.created)
        .put("helpful", n.helpful).put("unhelpful", n.unhelpful).put("shown", shown(n))
        .put("mine", n.author == viewer)
        .put("canRate", n.author != viewer && post.author != viewer)
        .put("rating", when (rating) { true -> "helpful"; false -> "unhelpful"; null -> JSONObject.NULL })

    /** Записи, к которым можно писать заметки: обычные, видимые, не свои. */
    private fun notablePost(me: Int, postId: Long): PostRow? =
        store.post(postId)?.takeIf { it.kind == "post" && canSeePost(me, it) && canSee(me, it.author) }

    private fun listNotes(me: Int, postId: Long): Resp {
        val post = notablePost(me, postId) ?: return error(404, "Нет такой записи")
        val notes = store.notesOf(postId)
        val mine = store.noteRatings(me, notes.map { it.id })
        // Показанные — сверху, дальше ждущие оценок
        val sorted = notes.sortedWith(compareByDescending<NoteRow> { shown(it) }.thenByDescending { it.helpful - it.unhelpful }.thenBy { it.id })
        return json(JSONObject().put("items", JSONArray(sorted.map { noteJson(it, me, mine[it.id], post) })).put("canWrite", post.author != me && notes.none { it.author == me }))
    }

    private fun addNote(me: Int, postId: Long, r: Req): Resp {
        val post = notablePost(me, postId) ?: return error(404, "Нет такой записи")
        if (post.author == me) return error(403, "К своей записи заметку не пишут")
        val body = bodyJson(r) ?: return error(400, "Нужен JSON")
        val text = body.optString("text").trim()
        if (text.length < MIN_NOTE) return error(400, "Заметка короче $MIN_NOTE знаков")
        if (text.length > MAX_NOTE) return error(400, "Заметка длиннее $MAX_NOTE знаков")
        val source = body.optString("source").trim()
        if (source.isNotEmpty() && (source.length > 500 || !Regex("^https?://\\S+$").matches(source))) return error(400, "Источник — ссылка http(s)")
        if (store.notesOf(postId).any { it.author == me }) return error(409, "Вы уже написали заметку к этой записи")
        if (store.notesBy(me, clock() - DAY) >= MAX_NOTES_PER_DAY) return error(429, "Не больше $MAX_NOTES_PER_DAY заметок в сутки")
        val row = store.addNote(postId, me, clock(), text, source)
        return json(noteJson(row, me, null, post), 201)
    }

    private fun deleteNote(me: Int, id: Long): Resp {
        val n = store.note(id) ?: return error(404, "Нет такой заметки")
        if (n.author != me && !isAdmin(me)) return error(403, "Удалить может только автор заметки")
        store.deleteNote(id)
        return empty()
    }

    /** PUT {helpful} — оценить, DELETE — снять оценку. Автор записи и автор заметки не оценивают. */
    private fun rateNote(me: Int, id: Long, r: Req): Resp {
        val before = store.note(id) ?: return error(404, "Нет такой заметки")
        val post = notablePost(me, before.postId) ?: return error(404, "Нет такой записи")
        if (before.author == me) return error(403, "Свою заметку не оценивают")
        if (post.author == me) return error(403, "Заметки к своей записи не оценивают")
        when (r.method) {
            "PUT" -> {
                val body = bodyJson(r) ?: return error(400, "Нужен JSON")
                if (!body.has("helpful")) return error(400, "Нужно helpful: true или false")
                store.rateNote(id, me, body.optBoolean("helpful"), clock())
            }
            "DELETE" -> store.unrateNote(id, me)
            else -> return error(405, "Метод не поддерживается")
        }
        val after = store.note(id) ?: return error(404, "Нет такой заметки")
        // Заметку начали показывать — сказать автору записи и автору заметки
        if (!shown(before) && shown(after)) {
            notify(post.author, post.author, mapOf("type" to "post_note", "postId" to post.id.toString(), "body" to after.text.take(120)))
            notify(after.author, after.author, mapOf("type" to "note_shown", "postId" to post.id.toString(), "body" to after.text.take(120)))
        }
        return json(noteJson(after, me, store.noteRatings(me, listOf(id))[id], post))
    }

    // ── Статистика автора ───────────────────────────────────────────

    /** Телефон отметил, какие чужие записи показал на экране: один человек — один просмотр. */
    private fun recordViews(me: Int, r: Req): Resp {
        val body = bodyJson(r) ?: return error(400, "Нужен JSON")
        val ids = body.optJSONArray("ids")?.let { a -> (0 until a.length()).map { a.optLong(it) } }.orEmpty().filter { it > 0 }.distinct().take(MAX_VIEWS_BATCH)
        val seen = ids.mapNotNull(store::post).filter { it.author != me && it.kind == "post" && canSeePost(me, it) }.map { it.id }
        store.recordViews(me, seen, clock())
        return empty()
    }

    /**
     * Статистика за days дней (1…90): просмотры, «нравится», комментарии,
     * новые подписчики; по дням и по часам (UTC — телефон сдвигает сам);
     * лучшие записи. Считаются записи, вышедшие за период.
     */
    private fun authorStats(me: Int, r: Req): Resp {
        val days = (r.query["days"]?.toIntOrNull() ?: 7).coerceIn(1, 90)
        val now = clock()
        val since = now - days * DAY
        val posts = (store.posts(me, null, null, STATS_POSTS)).filter { it.created >= since && it.kind == "post" && it.community == 0 }
        val ids = posts.map { it.id }
        val views = store.viewCounts(ids)
        val comments = store.commentCounts(ids)
        val byDay = IntArray(days)
        val byHour = IntArray(24)
        store.viewTimes(me, since, STATS_VIEWS).forEach { at ->
            val d = ((at - since) / DAY).toInt().coerceIn(0, days - 1)
            byDay[d]++
            byHour[((at / HOUR) % 24).toInt()]++
        }
        val followers = store.followers(me)
        val newFollowers = followers.count { (store.follow(it, me)?.created ?: 0) >= since }
        val top = posts.sortedByDescending { (views[it.id] ?: 0) + 5 * it.likes + 8 * (comments[it.id] ?: 0) }.take(5).map { p ->
            val o = runCatching { JSONObject(p.body) }.getOrDefault(JSONObject())
            JSONObject().put("id", p.id).put("text", o.optString("text").take(120)).put("createdAt", p.created)
                .put("views", views[p.id] ?: 0).put("likes", p.likes).put("comments", comments[p.id] ?: 0)
                .put("media", o.optJSONArray("media")?.length() ?: 0)
        }
        return json(
            JSONObject().put("days", days).put("posts", posts.size)
                .put("views", views.values.sum()).put("likes", posts.sumOf { it.likes }).put("comments", comments.values.sum())
                .put("followers", followers.size).put("newFollowers", newFollowers)
                .put("byDay", JSONArray(byDay.toList())).put("byHour", JSONArray(byHour.toList()))
                .put("top", JSONArray(top)),
        )
    }

    // ── Живой чат сообщества ────────────────────────────────────────

    private val chatRate = ConcurrentHashMap<Int, ArrayDeque<Long>>()

    private fun communityMessageJson(m: CommunityMessageRow): JSONObject {
        val body = runCatching { JSONObject(m.body) }.getOrDefault(JSONObject())
        val o = JSONObject().put("id", m.id).put("community", m.community).put("author", m.author)
            .put("text", body.optString("text")).put("sentAt", m.created)
        if (body.optLong("replyTo") > 0) o.put("replyTo", body.optLong("replyTo"))
        authorInfo(m.author)?.let { o.put("authorInfo", it) }
        return o
    }

    /** Кто из участников сейчас на связи. */
    private fun onlineMembers(community: Int): List<Int> = hub.onlineUsers().filter { store.isMember(community, it) }

    /** Событие всем участникам, кто на связи. */
    private fun broadcastCommunity(community: Int, o: JSONObject) {
        val text = o.toString()
        onlineMembers(community).forEach { hub.send(it, text) }
    }

    /**
     * Сообщения чата: читать и писать могут участники. ?after=N — новее N
     * (догнать), ?before=N — старее (листать назад); иначе — последние.
     * Заблокированные в обе стороны — не показываются.
     */
    private fun communityChat(me: Int, c: CommunityRow, r: Req): Resp {
        if (!store.isMember(c.id, me)) return error(403, "Сначала вступите в группу")
        val after = r.query["after"]?.toLongOrNull()
        val before = r.query["before"]?.toLongOrNull()
        val limit = (r.query["limit"]?.toIntOrNull() ?: 50).coerceIn(1, 100)
        val rows = store.communityMessages(c.id, after, before, limit).filter { !store.blockedEither(me, it.author) }
        return json(
            JSONObject().put("items", JSONArray(rows.map(::communityMessageJson)))
                .put("online", onlineMembers(c.id).size),
        )
    }

    /** Написать в чат: участник, до 1000 знаков, не чаще 20 сообщений в минуту. */
    private fun sayInCommunity(me: Int, c: CommunityRow, r: Req): Resp {
        if (!store.isMember(c.id, me)) return error(403, "Сначала вступите в группу")
        val body = bodyJson(r) ?: return error(400, "Нужен JSON")
        val text = body.optString("text").trim()
        if (text.isEmpty() || text.length > MAX_CHAT_TEXT) return error(400, "Текст — от 1 до $MAX_CHAT_TEXT знаков")
        val now = clock()
        val recent = chatRate.computeIfAbsent(me) { ArrayDeque() }
        synchronized(recent) {
            while (recent.isNotEmpty() && now - recent.first() > 60_000) recent.removeFirst()
            if (recent.size >= MAX_CHAT_PER_MINUTE) return error(429, "Слишком часто — подождите немного")
            recent.addLast(now)
        }
        val clean = JSONObject().put("text", text)
        body.optLong("replyTo").takeIf { it > 0 }?.let { clean.put("replyTo", it) }
        val row = store.addCommunityMessage(c.id, me, now, clean.toString())
        val out = communityMessageJson(row)
        broadcastCommunity(c.id, JSONObject().put("type", "community_chat").put("community", c.id).put("message", out))
        return json(out, 201)
    }

    // ── «Мгновения» ─────────────────────────────────────────────────

    /** Мгновения мои и тех, на кого я подписан (и кого мне видно), за сутки — свежие первыми. */
    private fun moments(me: Int): Resp {
        val rows = store.moments(store.following(me) + me, clock() - MOMENT_TTL).filter { canSee(me, it.userId) }
        return json(JSONObject().put("items", JSONArray(rows.map { momentJson(it) })))
    }

    private fun momentJson(m: MomentRow): JSONObject {
        val body = runCatching { JSONObject(m.body) }.getOrDefault(JSONObject())
        val o = JSONObject().put("user", m.userId).put("text", body.optString("text")).put("emoji", body.optString("emoji"))
            .put("createdAt", m.created)
        authorInfo(m.userId)?.let { o.put("authorInfo", it) }
        return o
    }

    /** Поставить своё мгновение (заменяет прежнее): до 60 знаков и эмодзи. */
    private fun setMoment(me: Int, r: Req): Resp {
        val body = bodyJson(r) ?: return error(400, "Нужен JSON")
        val text = body.optString("text").trim()
        val emoji = body.optString("emoji").trim().take(MAX_MOMENT_EMOJI)
        if (text.isEmpty() && emoji.isEmpty()) return error(400, "Пустое мгновение")
        if (text.length > MAX_MOMENT) return error(400, "Не длиннее $MAX_MOMENT знаков")
        val now = clock()
        store.setMoment(me, JSONObject().put("text", text).put("emoji", emoji).toString(), now)
        return json(momentJson(MomentRow(me, JSONObject().put("text", text).put("emoji", emoji).toString(), now)))
    }

    // ── «Продолжение следует» ───────────────────────────────────────

    private fun seriesOf(row: PostRow): JSONObject? = runCatching { JSONObject(row.body).optJSONObject("series") }.getOrNull()

    /** Части серии (свои записи автора, и отложенные — чтобы номера не повторялись). */
    private fun seriesParts(author: Int, id: Long): List<PostRow> =
        (store.posts(author, null, null, SERIES_SCAN) + store.scheduledPosts(author))
            .filter { seriesOf(it)?.optLong("id") == id }
            .sortedBy { seriesOf(it)?.optInt("part") ?: 0 }

    /**
     * Номер и название части: { id } — продолжение своей серии (номер —
     * следующий), { title } — новая серия (часть 1; номер серии — номер
     * записи). Чужая или незнакомая серия с названием — новая; без названия — без серии.
     */
    private fun seriesPart(me: Int, asked: JSONObject?): JSONObject? {
        if (asked == null) return null
        val id = asked.optLong("id", 0)
        val head = if (id > 0) store.post(id)?.takeIf { it.author == me && it.community == 0 } else null
        val headSeries = head?.let(::seriesOf)?.takeIf { it.optLong("id") == id }
        if (headSeries != null) {
            val last = seriesParts(me, id).maxOfOrNull { seriesOf(it)?.optInt("part") ?: 0 } ?: 1
            return JSONObject().put("id", id).put("title", headSeries.optString("title")).put("part", last + 1)
        }
        val title = asked.optString("title").trim().take(MAX_SERIES_TITLE)
        if (title.isEmpty()) return null
        return JSONObject().put("title", title).put("part", 1)
    }

    /** Мои серии: номер, название, сколько частей — для «Продолжение следует…». */
    private fun mySeries(me: Int): List<JSONObject> =
        (store.posts(me, null, null, SERIES_SCAN) + store.scheduledPosts(me))
            .mapNotNull(::seriesOf)
            .groupBy { it.optLong("id") }
            .filterKeys { it > 0 }
            .map { (id, parts) ->
                val first = parts.minByOrNull { it.optInt("part") } ?: parts.first()
                JSONObject().put("id", id).put("title", first.optString("title")).put("parts", parts.maxOf { it.optInt("part") })
            }
            .sortedByDescending { it.optLong("id") }

    /** Серия целиком: название, ждёте ли, части по порядку (только те, что видны). */
    private fun seriesPage(me: Int, id: Long?): Resp {
        val head = id?.let(store::post) ?: return error(404, "Нет такой серии")
        if (seriesOf(head)?.optLong("id") != head.id) return error(404, "Нет такой серии")
        if (!canSeePost(me, head)) return error(403, "Закрытый профиль")
        val parts = seriesParts(head.author, head.id).filter { canSeePost(me, it) }
        val liked = store.likedBy(me, parts.map { it.id })
        val counts = store.commentCounts(parts.map { it.id })
        return json(
            JSONObject().put("id", head.id).put("title", seriesOf(head)?.optString("title").orEmpty())
                .put("author", head.author)
                .put("following", store.followedSeries(me, listOf(head.id)).isNotEmpty())
                .put("followers", store.seriesFollowers(head.id).size)
                .put("items", JSONArray(parts.map { postJson(it, it.id in liked, me, counts[it.id] ?: 0) })),
        )
    }

    /** «Ждать продолжения» (PUT) или перестать (DELETE). */
    private fun followSeries(me: Int, id: Long?, method: String): Resp {
        val head = id?.let(store::post) ?: return error(404, "Нет такой серии")
        if (seriesOf(head)?.optLong("id") != head.id) return error(404, "Нет такой серии")
        if (!canSeePost(me, head)) return error(403, "Закрытый профиль")
        if (head.author == me) return error(422, "Это ваша серия")
        when (method) {
            "PUT" -> store.setSeriesFollow(head.id, me, true)
            "DELETE" -> store.setSeriesFollow(head.id, me, false)
            else -> return error(405, "PUT или DELETE")
        }
        return json(JSONObject().put("following", method == "PUT").put("followers", store.seriesFollowers(head.id).size))
    }

    /** Вышла часть 2 и дальше — пуш тем, кто ждёт (и кому она видна). */
    private fun notifySeries(row: PostRow) {
        if (row.kind != "post" || row.community != 0) return
        val s = seriesOf(row) ?: return
        val part = s.optInt("part")
        if (part < 2) return
        val body = "$part · ${s.optString("title")}".take(120)
        store.seriesFollowers(s.optLong("id")).filter { it != row.author && canSeePost(it, row) }.forEach { id ->
            event(id, JSONObject().put("type", "series").put("post", row.id).put("series", s.optLong("id")).put("part", part))
            notify(id, row.author, mapOf("type" to "series", "postId" to row.id.toString(), "body" to body))
        }
    }

    // ── «Капсулы встречи» ────────────────────────────────────────────

    /**
     * Капсула: получателю, пока запечатана, — только от кого и когда; текст —
     * после встречи. Автор свой текст видит всегда.
     */
    private fun capsuleJson(c: CapsuleRow, viewer: Int): JSONObject {
        val o = JSONObject().put("id", c.id).put("from", c.author).put("to", c.recipient)
            .put("createdAt", c.created).put("openedAt", c.opened)
        if (c.author == viewer || c.opened > 0) {
            val body = runCatching { JSONObject(c.body) }.getOrDefault(JSONObject())
            o.put("text", body.optString("text"))
        }
        authorInfo(if (c.author == viewer) c.recipient else c.author)?.let { o.put("peerInfo", it) }
        return o
    }

    /** Запечатать послание другу до следующей встречи (подтверждённого «были вместе»). */
    private fun createCapsule(me: Int, r: Req): Resp {
        val body = bodyJson(r) ?: return error(400, "Нужен JSON")
        val to = body.optInt("to")
        val text = body.optString("text").trim()
        if (text.isEmpty() || text.length > MAX_CAPSULE) return error(400, "Текст — от 1 до $MAX_CAPSULE знаков")
        if (cleanCompanions(me, JSONArray().put(to)).isEmpty()) return error(403, "Капсулу можно оставить только другу")
        if (store.sealedBetween(me, to).count { it.author == me } >= MAX_SEALED) return error(422, "Не больше $MAX_SEALED запечатанных капсул одному человеку")
        val row = store.createCapsule(me, to, clock(), JSONObject().put("text", text).toString())
        // Получателю — что его ждёт капсула (без текста)
        event(to, JSONObject().put("type", "capsule").put("capsule", row.id).put("from", me))
        notify(to, me, mapOf("type" to "capsule_sealed", "capsuleId" to row.id.toString()))
        return json(capsuleJson(row, me), 201)
    }

    /** Встреча подтверждена: открыть запечатанные капсулы между двумя людьми, сказать обоим. */
    private fun openCapsules(a: Int, b: Int) {
        val sealed = store.sealedBetween(a, b)
        if (sealed.isEmpty()) return
        val now = clock()
        sealed.forEach { store.openCapsule(it.id, now) }
        for ((who, peer) in listOf(a to b, b to a)) {
            event(who, JSONObject().put("type", "capsule").put("opened", sealed.size).put("peer", peer))
            notify(who, peer, mapOf("type" to "capsule_open", "count" to sealed.size.toString()))
        }
    }

    /** Ждут подтверждения: чек-ины друзей за последние 200 записей, где вы отмечены, но ещё не подтвердили. */
    private fun witnessRequests(me: Int): Resp {
        val authors = (store.following(me) + store.followers(me)).distinct() - me
        val rows = if (authors.isEmpty()) emptyList() else store.postsBy(authors, null, null, 200)
        val waiting = rows.filter { row ->
            val c = runCatching { JSONObject(row.body).optJSONObject("checkIn") }.getOrNull() ?: return@filter false
            me in ids(c.optJSONArray("with")) && me !in ids(c.optJSONArray("witnessed")) && canSeePost(me, row)
        }
        val counts = store.commentCounts(waiting.map { it.id })
        val liked = store.likedBy(me, waiting.map { it.id })
        return json(JSONObject().put("items", JSONArray(waiting.map { postJson(it, it.id in liked, me, counts[it.id] ?: 0) })))
    }

    /**
     * Видна ли запись: личная — как автор (canSee); в сообществе — всем,
     * кроме заблокированных и при бане автора (сообщества открытые).
     */
    private fun canSeePost(viewer: Int, post: PostRow): Boolean {
        // Отложенная запись до выхода — только автору
        if (post.kind == "scheduled") return viewer == post.author
        if (post.community == 0) return canSee(viewer, post.author)
        if (post.author == viewer) return true
        val c = store.community(post.community) ?: return false
        if (!communityVisible(viewer, c)) return false
        return store.user(post.author)?.banned == false && !store.blockedEither(viewer, post.author)
    }

    // ── Сообщества ───────────────────────────────────────────────────

    /** Сообщество видно, если создатель не забанен и не заблокирован (в любую сторону). */
    private fun communityVisible(viewer: Int, c: CommunityRow): Boolean =
        c.owner == viewer || (store.user(c.owner)?.banned == false && !store.blockedEither(viewer, c.owner))

    private fun communityJson(c: CommunityRow, me: Int): JSONObject {
        val o = runCatching { JSONObject(c.body) }.getOrDefault(JSONObject())
        o.put("id", c.id).put("name", c.name).put("topic", c.topic).put("ownerId", c.owner)
            .put("members", store.memberCount(c.id)).put("joined", store.isMember(c.id, me)).put("mine", c.owner == me)
            .put("muted", false).put("posts", JSONArray()).put("createdAt", c.created)
        if (!o.has("description")) o.put("description", "")
        authorInfo(c.owner)?.let { o.put("ownerInfo", it) }
        return o
    }

    /**
     * Тело сообщества — только известные поля: описание, заставка
     * (seed или загруженное фото), сведения, витрина, фон (без своего
     * фото — его файл живёт на телефоне), цвет, правила записей.
     * null — загрузка ещё не закончена или не своя.
     */
    private fun cleanCommunity(me: Int, b: JSONObject, communityId: Int): JSONObject? {
        val o = JSONObject().put("description", b.optString("description").take(1000)).put("seed", b.optInt("seed"))
            .put("onlyOwnerPosts", b.optBoolean("onlyOwnerPosts")).put("accent", b.optString("accent").take(20))
        val cover = b.optJSONObject("cover")
        if (cover != null) {
            val m = cleanMedia(me, JSONArray().put(cover), 1) ?: return null
            o.put("cover", if (m.length() > 0) m.getJSONObject(0) else JSONObject.NULL)
        } else o.put("cover", JSONObject.NULL)
        val info = b.optJSONObject("info") ?: JSONObject()
        o.put("info", JSONObject().apply {
            for (k in listOf("about", "website", "phone", "email", "address", "hours")) put(k, info.optString(k).take(if (k == "about") 2000 else 200))
        })
        val shop = JSONArray()
        val items = b.optJSONArray("shop") ?: JSONArray()
        for (i in 0 until minOf(items.length(), 100)) {
            val pr = items.optJSONObject(i) ?: continue
            val photos = cleanMedia(me, pr.optJSONArray("photos"), 10) ?: return null
            shop.put(JSONObject().put("id", pr.optLong("id")).put("title", pr.optString("title").take(120)).put("price", pr.optLong("price"))
                .put("description", pr.optString("description").take(2000)).put("photos", photos).put("category", pr.optString("category").take(60))
                .put("inStock", pr.optBoolean("inStock", true)).put("url", pr.optString("url").take(500)).put("seed", pr.optInt("seed")))
        }
        o.put("shop", shop)
        val bd = b.optJSONObject("backdrop")
        o.put("backdrop", if (bd != null && bd.optString("style") != "photo") JSONObject().put("style", bd.optString("style").take(20)).put("dim", bd.optDouble("dim", 0.35)) else JSONObject.NULL)
        // Закрепить можно только запись этой группы
        val pin = if (b.isNull("pinnedPostId")) 0L else b.optLong("pinnedPostId")
        o.put("pinnedPostId", if (pin > 0 && communityId != 0 && store.post(pin)?.community == communityId) pin else JSONObject.NULL)
        return o
    }

    private fun createCommunity(me: Int, r: Req): Resp {
        val b = bodyJson(r) ?: return error(400, "Нужен JSON")
        val name = b.optString("name").trim().take(MAX_TITLE)
        if (name.isEmpty()) return error(400, "Нужно название")
        if (store.communitiesOf(me).count { it.owner == me } >= 50) return error(429, "Не больше 50 своих групп")
        val body = cleanCommunity(me, b, 0) ?: return error(422, "Загрузка не закончена")
        val row = store.createCommunity(me, name, b.optString("topic").take(40), clock(), body.toString())
        return json(communityJson(row, me), 201)
    }

    /** PATCH — тело целиком (как его видит владелец), название и тема — если есть. */
    private fun updateCommunity(me: Int, c: CommunityRow, r: Req): Resp {
        if (c.owner != me) return error(403, "Не ваша группа")
        val b = bodyJson(r) ?: return error(400, "Нужен JSON")
        val name = b.optString("name").trim().take(MAX_TITLE).ifEmpty { c.name }
        val topic = if (b.has("topic")) b.optString("topic").take(40) else c.topic
        val body = cleanCommunity(me, b, c.id) ?: return error(422, "Загрузка не закончена")
        // Файлы, которых больше нет в группе (старая заставка, фото товаров), — удалить
        val before = mediaPaths(c.body)
        store.updateCommunity(c.id, name, topic, body.toString())
        (before - mediaPaths(body.toString())).forEach(::dropUpload)
        return json(communityJson(store.community(c.id) ?: c, me))
    }

    /** Загрузки в теле сообщества: заставка и фото товаров. */
    private fun mediaPaths(body: String): Set<String> {
        val o = runCatching { JSONObject(body) }.getOrNull() ?: return emptySet()
        val out = HashSet<String>()
        o.optJSONObject("cover")?.optString("path")?.let(out::add)
        val shop = o.optJSONArray("shop") ?: JSONArray()
        for (i in 0 until shop.length()) {
            val ph = shop.optJSONObject(i)?.optJSONArray("photos") ?: continue
            for (j in 0 until ph.length()) ph.optJSONObject(j)?.optString("path")?.let(out::add)
        }
        return out.filter { it.contains("/v1/uploads/") }.toSet()
    }

    private fun dropUpload(path: String) {
        val id = path.substringAfterLast('/')
        store.deleteUpload(id)
        fileOf(id).delete()
    }

    /** Удалить сообщество: записи, их файлы и файлы самой группы. */
    private fun purgeCommunity(c: CommunityRow) {
        var after: PostRow? = null
        while (true) {
            val chunk = store.communityPosts(c.id, after?.created, after?.id, 200)
            chunk.forEach { purgeMedia(it.body) }
            if (chunk.size < 200) break
            after = chunk.last()
        }
        mediaPaths(c.body).forEach(::dropUpload)
        store.deleteCommunity(c.id)
    }

    private fun communityPage(me: Int, c: CommunityRow, r: Req): Resp {
        val limit = (r.query["limit"]?.toIntOrNull() ?: 20).coerceIn(1, 100)
        val after = r.query["cursor"]?.let(::decodeCursor)
        val rows = store.communityPosts(c.id, after?.first, after?.second, limit + 1)
        val page = rows.take(limit)
        val chunk = page.filter { canSeePost(me, it) }
        val liked = store.likedBy(me, chunk.map { it.id })
        val counts = store.commentCounts(chunk.map { it.id })
        val next = if (rows.size > limit) page.last().let { encodeCursor(it.created, it.id) } else null
        val items = JSONArray(chunk.map { postJson(it, it.id in liked, me, counts[it.id] ?: 0).put("community", c.id) })
        return json(JSONObject().put("items", items).put("next", next ?: JSONObject.NULL))
    }

    // ── PRISM ────────────────────────────────────────────────────────

    private fun prismJson(row: PostRow, liked: Boolean, viewer: Int, comments: Int = 0): JSONObject {
        val o = postJson(row, liked, viewer, comments)
        o.remove("outboxKey"); o.remove("minutesAgo")
        if (!o.has("caption")) o.put("caption", "")
        o.put("saved", false)
        return o
    }

    private fun createPrism(me: Int, r: Req): Resp {
        val b = bodyJson(r) ?: return error(400, "Нужен JSON")
        val video = b.optJSONObject("video") ?: return error(400, "Нужно видео")
        val v = cleanMedia(me, JSONArray().put(video), 1) ?: return error(422, "Загрузка не закончена")
        if (v.length() == 0 || !v.getJSONObject(0).optString("path").contains("/v1/uploads/")) return error(400, "Видео — загрузкой")
        val cover = b.optJSONObject("cover")?.let { cleanMedia(me, JSONArray().put(it), 1) ?: return error(422, "Загрузка не закончена") }
        val caption = b.optString("caption")
        if (caption.length > MAX_TEXT) return error(400, "Подпись длиннее $MAX_TEXT знаков")
        val clean = JSONObject().put("caption", caption).put("music", b.optString("music").take(120))
            .put("seed", b.optInt("seed")).put("durationMs", b.optInt("durationMs", 9_000).coerceIn(0, 10 * 60_000))
            .put("video", v.getJSONObject(0))
            .put("cover", if (cover != null && cover.length() > 0) cover.getJSONObject(0) else JSONObject.NULL)
        val row = store.createPost(me, clock(), clean.toString(), kind = "prism")
        return json(prismJson(row, false, me), 201)
    }

    private fun prismPage(me: Int, r: Req): Resp {
        val limit = (r.query["limit"]?.toIntOrNull() ?: 20).coerceIn(1, 100)
        val after = r.query["cursor"]?.let(::decodeCursor)
        val rows = store.prisms(after?.first, after?.second, limit + 1)
        val page = rows.take(limit)
        val chunk = page.filter { canSee(me, it.author) }
        val liked = store.likedBy(me, chunk.map { it.id })
        val counts = store.commentCounts(chunk.map { it.id })
        val next = if (rows.size > limit) page.last().let { encodeCursor(it.created, it.id) } else null
        val items = JSONArray(chunk.map { prismJson(it, it.id in liked, me, counts[it.id] ?: 0) })
        return json(JSONObject().put("items", items).put("next", next ?: JSONObject.NULL))
    }

    // ── «Актуальное» ─────────────────────────────────────────────────

    /** Подборки своих историй: только свои истории, не больше 50 подборок по 100. */
    private fun saveHighlights(me: Int, r: Req): Resp {
        val arr = bodyJson(r)?.optJSONArray("items") ?: return error(400, "Нужен items")
        val out = JSONArray()
        for (i in 0 until minOf(arr.length(), 50)) {
            val h = arr.optJSONObject(i) ?: continue
            val ids = h.optJSONArray("stories") ?: JSONArray()
            val mine = (0 until ids.length()).map { ids.optLong(it) }.distinct()
                .filter { id -> store.story(id)?.author == me }.take(100)
            if (mine.isEmpty()) continue
            val cover = h.optLong("cover").takeIf { it in mine } ?: mine.first()
            out.put(JSONObject().put("id", h.optLong("id")).put("title", h.optString("title").take(40)).put("stories", JSONArray(mine)).put("cover", cover))
        }
        store.setHighlights(me, out.toString())
        return empty()
    }

    /** «Актуальное» человека: истории внутри — целиком, даже старше суток. */
    private fun highlightsOf(me: Int, owner: Int): Resp {
        val arr = runCatching { JSONArray(store.highlights(owner)) }.getOrDefault(JSONArray())
        val close = owner == me || me in store.closeFriends(owner)
        val items = JSONArray()
        for (i in 0 until arr.length()) {
            val h = arr.optJSONObject(i) ?: continue
            val ids = h.optJSONArray("stories") ?: JSONArray()
            val rows = (0 until ids.length()).mapNotNull { store.story(ids.optLong(it)) }
                .filter { it.author == owner && (!it.closeFriends || close) }
            if (rows.isEmpty()) continue
            val cover = h.optLong("cover").takeIf { c -> rows.any { it.id == c } } ?: rows.first().id
            items.put(JSONObject().put("id", h.optLong("id")).put("owner", owner).put("title", h.optString("title"))
                .put("stories", JSONArray(rows.map { it.id })).put("cover", cover)
                .put("storyList", JSONArray(rows.map { storyJson(it, me, true) })))
        }
        return json(JSONObject().put("items", items))
    }

    // ── Переписки ────────────────────────────────────────────────────

    private fun chatJson(c: ChatRow, me: Int): JSONObject {
        val ms = store.members(c.id)
        val o = JSONObject().put("id", c.id).put("kind", c.kind).put("title", c.title).put("owner", c.owner)
            .put("members", JSONArray(ms.map { it.userId })).put("admins", JSONArray(ms.filter { it.admin }.map { it.userId }))
            .put("accepted", ms.firstOrNull { it.userId == me }?.accepted ?: false)
        if (c.direct) ms.firstOrNull { it.userId != me }?.let { m -> store.user(m.userId)?.let { o.put("user", userJson(it)) } }
        return o
    }

    /** Переписки человека — немного, без страниц; новые сверху. */
    private fun myChats(me: Int): Resp =
        json(JSONObject().put("items", JSONArray(store.chatsOf(me).sortedByDescending { it.created }.map { chatJson(it, me) })))

    private fun createGroup(me: Int, r: Req): Resp {
        val body = bodyJson(r) ?: return error(400, "Нужен JSON")
        val id = body.optInt("id")
        if (id !in 1..1_499_999_999) return error(400, "Номер группы")
        val title = body.optString("title").trim().take(MAX_TITLE)
        if (title.isEmpty()) return error(400, "Нужно название")
        val arr = body.optJSONArray("members") ?: JSONArray()
        // Заблокированных (в любую сторону) в группу не добавить — иначе блокировку обошли бы группой
        val ids = (0 until arr.length()).map { arr.optInt(it) }
            .filter { it != me && store.user(it)?.banned == false && !store.blockedEither(me, it) }.distinct().take(MAX_MEMBERS - 1)
        val members = listOf(MemberRow(id, me, admin = true, accepted = true)) + ids.map { MemberRow(id, it, admin = false, accepted = true) }
        if (!store.createChat(ChatRow(id, "group", title, me, clock()), members)) return error(409, "Номер занят")
        groupChanged(id)
        return json(chatJson(store.chat(id)!!, me), 201)
    }

    /** Личная переписка с человеком: одна на пару, номер выбирает сервер. */
    private fun direct(me: Int, r: Req): Resp {
        val other = bodyJson(r)?.optInt("user") ?: return error(400, "Нужен user")
        if (other == me) return error(400, "Это вы")
        store.user(other)?.takeIf { !it.banned } ?: return error(404, "Нет такого человека")
        if (store.blockedEither(me, other)) return error(403, "Нельзя написать")
        synchronized(lock) {
            store.directChat(me, other)?.let { return json(chatJson(it, me)) }
            var id: Int
            do { id = 1_500_000_000 + java.util.concurrent.ThreadLocalRandom.current().nextInt(600_000_000) } while (store.chat(id) != null)
            // Тот, кому пишут, видит переписку как запрос, пока не ответит или не примет
            store.createChat(ChatRow(id, "direct", "", me, clock()), listOf(MemberRow(id, me, false, true), MemberRow(id, other, false, false)))
            return json(chatJson(store.chat(id)!!, me), 201)
        }
    }

    /** «Личное»: найти или завести (номер — из того же ряда, что у личных переписок). */
    private fun selfChat(me: Int): ChatRow = synchronized(lock) {
        store.chatsOf(me).firstOrNull { it.kind == "self" }?.let { return it }
        var id: Int
        do { id = 1_500_000_000 + java.util.concurrent.ThreadLocalRandom.current().nextInt(600_000_000) } while (store.chat(id) != null)
        store.createChat(ChatRow(id, "self", "", me, clock()), listOf(MemberRow(id, me, true, true)))
        store.chat(id)!!
    }

    private fun renameGroup(me: Int, chatId: Int?, r: Req): Resp {
        val chat = chatId?.let(store::chat) ?: return error(404, "Нет такой группы")
        if (chat.direct) return error(400, "Это не группа")
        if (store.members(chat.id).none { it.userId == me && (it.admin || chat.owner == me) }) return error(403, "Только админы")
        val title = bodyJson(r)?.optString("title")?.trim()?.take(MAX_TITLE).orEmpty()
        if (title.isEmpty()) return error(400, "Нужно название")
        store.updateChatTitle(chat.id, title)
        groupChanged(chat.id)
        return json(chatJson(store.chat(chat.id)!!, me))
    }

    private fun membership(me: Int, chatId: Int?, what: String, userId: Int?, method: String): Resp {
        val chat = chatId?.let(store::chat) ?: return error(404, "Нет такой группы")
        if (chat.direct || userId == null) return error(400, "Это не группа")
        val ms = store.members(chat.id)
        val mine = ms.firstOrNull { it.userId == me } ?: return error(403, "Вы не в группе")
        val isAdmin = mine.admin || chat.owner == me
        if (what == "members") {
            when (method) {
                "PUT" -> {
                    if (!isAdmin) return error(403, "Только админы")
                    if (store.user(userId)?.banned != false) return error(404, "Нет такого человека")
                    if (store.blockedEither(me, userId)) return error(403, "Нельзя добавить")
                    if (ms.size >= MAX_MEMBERS) return error(409, "Группа заполнена")
                    if (ms.none { it.userId == userId }) store.saveMember(MemberRow(chat.id, userId, false, true))
                }
                "DELETE" -> {
                    if (userId != me && !isAdmin) return error(403, "Только админы")
                    if (userId == chat.owner && userId != me) return error(403, "Создателя не убрать")
                    store.removeMember(chat.id, userId)
                    // Убранному — тоже: пусть его телефон уберёт переписку
                    hub.send(userId, groupEvent(chat.id).toString())
                }
                else -> return error(405, "PUT или DELETE")
            }
        } else {
            if (chat.owner != me) return error(403, "Только создатель")
            val m = ms.firstOrNull { it.userId == userId } ?: return error(404, "Не в группе")
            when (method) {
                "PUT" -> store.saveMember(m.copy(admin = true))
                "DELETE" -> store.saveMember(m.copy(admin = false))
                else -> return error(405, "PUT или DELETE")
            }
        }
        groupChanged(chat.id)
        return empty()
    }

    private fun groupEvent(chatId: Int): JSONObject {
        val c = store.chat(chatId)
        val ms = store.members(chatId)
        return JSONObject().put("type", "group").put("chat", chatId).put("title", c?.title.orEmpty())
            .put("members", JSONArray(ms.map { it.userId })).put("admins", JSONArray(ms.filter { it.admin }.map { it.userId }))
    }

    private fun groupChanged(chatId: Int) {
        val ev = groupEvent(chatId).toString()
        hub.sendAll(store.members(chatId).map { it.userId }, ev)
    }

    /** Сообщение для того, кто смотрит: «моё ли», кто автор. */
    private fun messageJson(row: MessageRow, viewer: Int): JSONObject {
        val o = runCatching { JSONObject(row.body) }.getOrDefault(JSONObject())
        o.put("id", row.id).put("fromMe", row.author == viewer).put("authorId", row.author).put("sentAt", row.sentAt)
            .put("delivered", true).put("pending", false).put("readBy", JSONArray())
        if (!o.has("time")) o.put("time", "")
        authorInfo(row.author)?.let { o.put("authorInfo", it) }
        return o
    }

    private fun sendMessage(me: Int, chatId: Int, r: Req): Resp {
        val chat = store.chat(chatId) ?: return error(404, "Нет такой переписки")
        val ms = store.members(chatId)
        val mine = ms.firstOrNull { it.userId == me } ?: return error(403, "Вы не в переписке")
        // Личная переписка с тем, кто заблокировал (или кого заблокировали), — закрыта
        if (chat.direct && ms.any { it.userId != me && store.blockedEither(me, it.userId) }) return error(403, "Нельзя написать")
        val body = bodyJson(r) ?: return error(400, "Нужен JSON")
        if (body.optString("text").length > MAX_ENVELOPE) return error(400, "Слишком длинное сообщение")
        val media = cleanMedia(me, body.optJSONArray("attachments"), 10) ?: return error(422, "Загрузка не закончена")
        listOf("id", "fromMe", "authorId", "authorInfo", "sentAt", "delivered", "pending", "readBy").forEach(body::remove)
        body.put("attachments", media)
        if (!body.has("text")) body.put("text", "")
        // Ответил — значит, принял переписку
        if (!mine.accepted) store.saveMember(mine.copy(accepted = true))
        // Время сервера в переписке не повторяется: по нему находят сообщение (удалить в «Личном», жалоба)
        val sentAt = synchronized(lastSentAt) {
            val t = maxOf(clock(), (lastSentAt[chat.id] ?: 0) + 1)
            lastSentAt[chat.id] = t
            if (lastSentAt.size > 50_000) lastSentAt.clear()
            t
        }
        val row = store.addMessage(chat.id, me, sentAt, body.toString())
        val event = JSONObject().put("type", "message").put("chat", chat.id)
        if (chat.kind == "self") {
            // Свои телефоны (и этот — он узнает своё по полю device); пушей нет
            hub.send(me, JSONObject(event.toString()).put("message", messageJson(row, me)).toString())
            return json(messageJson(row, me), 201)
        }
        // Тем, кто заблокировал автора (общая группа), — ни события, ни пуша
        val to = ms.filter { it.userId != me && !store.blockedEither(me, it.userId) }
        to.forEach { m -> hub.send(m.userId, JSONObject(event.toString()).put("message", messageJson(row, m.userId)).toString()) }
        // Кто не на связи — пуш. Секретное — без текста: сервер его и не знает
        val secret = body.optBoolean("secret")
        val preview = if (secret) "" else body.optString("text").take(120)
        val data = mapOf("type" to "message", "chatId" to chat.id.toString(), "body" to preview)
        to.filter { !hub.online(it.userId) }.forEach { m -> notify(m.userId, me, data) }
        return json(messageJson(row, me), 201)
    }

    private fun chatPage(me: Int, chatId: Int, r: Req): Resp {
        if (store.members(chatId).none { it.userId == me }) return error(403, "Вы не в переписке")
        val limit = (r.query["limit"]?.toIntOrNull() ?: 20).coerceIn(1, 100)
        val rows = store.messages(chatId, r.query["cursor"]?.toLongOrNull(), limit + 1)
        val chunk = rows.take(limit)
        val next = if (rows.size > limit) chunk.last().id.toString() else null
        return json(JSONObject().put("items", JSONArray(chunk.map { messageJson(it, me) })).put("next", next ?: JSONObject.NULL))
    }

    /**
     * «Прочитано» — остальным участникам. Кто ещё не принял запрос на
     * переписку, «прочитано» не отправляет: автор не узнает, что прочли.
     */
    fun read(me: Int, chatId: Int, upTo: Long) {
        val ms = store.members(chatId)
        val mine = ms.firstOrNull { it.userId == me } ?: return
        if (!mine.accepted || upTo <= 0) return
        val ev = JSONObject().put("type", "read").put("chat", chatId).put("user", me).put("upTo", upTo).toString()
        hub.sendAll(ms.filter { it.userId != me }.map { it.userId }, ev)
    }

    /** Кадр от телефона по живому каналу: «печатает» и «прочитано». */
    fun onClientFrame(me: Int, text: String) {
        // Аккаунт удалён или забанен, пока соединение было открыто, — молчим
        if (store.user(me)?.banned != false) return
        val o = runCatching { JSONObject(text) }.getOrNull() ?: return
        val chatId = o.optInt("chat")
        when (o.optString("type")) {
            "read" -> read(me, chatId, o.optLong("upTo"))
            "typing" -> {
                val ms = store.members(chatId)
                val mine = ms.firstOrNull { it.userId == me } ?: return
                if (!mine.accepted || ms.size > 50) return
                if (ms.size == 2 && ms.any { it.userId != me && store.blockedEither(me, it.userId) }) return
                val ev = JSONObject().put("type", "typing").put("chat", chatId).put("user", me).put("on", o.optBoolean("on")).toString()
                hub.sendAll(ms.filter { it.userId != me }.map { it.userId }, ev)
            }
        }
    }

    // ── Подписки ─────────────────────────────────────────────────────

    private fun people(ids: List<Int>, me: Int): Resp =
        json(JSONObject().put("items", JSONArray(ids.mapNotNull(store::user).map { userJson(it, me) })))

    /** Подписаться (закрытому профилю — заявка) или отписаться / отозвать заявку. */
    private fun follow(me: Int, target: Int?, method: String): Resp {
        val u = target?.let(store::user) ?: return error(404, "Нет такого человека")
        if (u.id == me) return error(400, "Это вы")
        if (method == "PUT" && (u.banned || store.blockedEither(me, u.id))) return error(403, "Нельзя подписаться")
        val existing = store.follow(me, u.id)
        return when (method) {
            "PUT" -> {
                if (existing == null || !existing.accepted) {
                    // Закрытый профиль — заявка; но если он сам на меня подписан (принимаю его заявку) — сразу
                    val accepted = !u.closed || store.follow(u.id, me)?.accepted == true
                    store.saveFollow(FollowRow(me, u.id, accepted, clock()))
                    event(u.id, JSONObject().put("type", "follow").put("user", me).put("state", if (accepted) "follow" else "request"))
                    notify(u.id, me, mapOf("type" to if (accepted) "new_follower" else "follow_request"))
                }
                val state = if (store.follow(me, u.id)?.accepted == true) "following" else "requested"
                json(JSONObject().put("state", state))
            }
            "DELETE" -> {
                store.removeFollow(me, u.id)
                // Отписался — эфиры «для друзей» этого человека больше не для него
                leaveFriendsLives(u.id, me)
                json(JSONObject().put("state", "none"))
            }
            else -> error(405, "PUT или DELETE")
        }
    }

    // ── Комментарии ──────────────────────────────────────────────────

    private fun commentJson(c: CommentRow, liked: Boolean): JSONObject {
        val o = runCatching { JSONObject(c.body) }.getOrDefault(JSONObject())
        o.put("id", c.id).put("post", c.postId).put("author", c.author).put("createdAt", c.created).put("minutesAgo", 0)
            .put("likes", c.likes).put("liked", liked)
        if (!o.has("text")) o.put("text", "")
        if (!o.has("replyTo")) o.put("replyTo", "")
        authorInfo(c.author)?.let { o.put("authorInfo", it) }
        return o
    }

    private fun commentPage(me: Int, post: PostRow, r: Req): Resp {
        val limit = (r.query["limit"]?.toIntOrNull() ?: 50).coerceIn(1, 100)
        val rows = store.comments(post.id, r.query["cursor"]?.toLongOrNull(), limit + 1)
        val chunk = rows.take(limit)
        val liked = store.commentsLikedBy(me, chunk.map { it.id })
        val next = if (rows.size > limit) chunk.last().id.toString() else null
        // Курсор — по всем, а показываем без заблокированных и забаненных
        val shown = chunk.filter { visibleComment(me, it) }
        return json(JSONObject().put("items", JSONArray(shown.map { commentJson(it, it.id in liked) })).put("next", next ?: JSONObject.NULL))
    }

    private fun addComment(me: Int, post: PostRow, r: Req): Resp {
        if (post.commentsOff && post.author != me) return error(403, "Автор выключил комментарии")
        val body = bodyJson(r) ?: return error(400, "Нужен JSON")
        val text = body.optString("text").trim()
        if (text.length > MAX_COMMENT) return error(400, "Комментарий длиннее $MAX_COMMENT знаков")
        // Стикер-загрузка — только своя и целиком: иначе при удалении комментария
        // модератором (purgeMedia) стёрся бы чужой файл
        val sticker = body.optJSONObject("sticker")?.let { s ->
            val m = cleanMedia(me, JSONArray().put(s), 1) ?: return error(422, "Загрузка не закончена")
            m.optJSONObject(0)
        }
        // Фото, видео и гифки — до четырёх, только свои законченные загрузки
        // (или встроенные гифки без загрузки); только фото и видео
        val media = cleanMedia(me, body.optJSONArray("media"), MAX_COMMENT_MEDIA) ?: return error(422, "Загрузка не закончена")
        for (i in 0 until media.length()) {
            val kind = media.optJSONObject(i)?.optString("kind")
            if (kind != "Photo" && kind != "Video") return error(400, "В комментарий — только фото, видео и гифки")
            media.optJSONObject(i)?.remove("sticker")
        }
        if (text.isEmpty() && sticker == null && media.length() == 0) return error(400, "Пустой комментарий")
        val clean = JSONObject().put("text", text).put("replyTo", body.optString("replyTo").take(60))
        if (sticker != null) clean.put("sticker", sticker)
        if (media.length() > 0) clean.put("media", media)
        val row = store.createComment(post.id, me, clock(), clean.toString())
        val out = commentJson(row, false)
        if (post.author != me) {
            event(post.author, JSONObject().put("type", "comment").put("post", post.id).put("comment", out))
            val preview = text.ifEmpty { if (media.length() > 0) "📷" else "🙂" }
            notify(post.author, me, mapOf("type" to "comment", "postId" to post.id.toString(), "body" to preview.take(120)))
        }
        return json(out, 201)
    }

    // ── Истории ──────────────────────────────────────────────────────

    /** Видит ли историю: свой, можно смотреть автора и (если «для близких») — в близких. */
    private fun storyVisible(me: Int, st: StoryRow): Boolean {
        if (st.author == me) return true
        if (!canSee(me, st.author)) return false
        if (store.follow(me, st.author)?.accepted != true) return false
        return !st.closeFriends || me in store.closeFriends(st.author)
    }

    private fun storyJson(st: StoryRow, me: Int, seen: Boolean): JSONObject {
        val o = runCatching { JSONObject(st.body) }.getOrDefault(JSONObject())
        o.put("id", st.id).put("author", st.author).put("createdAt", st.created).put("expiresAt", st.expires)
            .put("close", st.closeFriends).put("seen", seen)
        if (!o.has("text")) o.put("text", "")
        // Кто смотрел — только автору
        val views = if (st.author == me) store.storyViews(st.id) else emptyList()
        o.put("views", JSONArray(views.map { JSONObject().put("user", it.userId).put("at", it.at).put("liked", it.liked) }))
        authorInfo(st.author)?.let { o.put("authorInfo", it) }
        return o
    }

    private fun stories(me: Int): Resp {
        val now = clock()
        val rows = store.stories(store.following(me) + me, now).filter { storyVisible(me, it) }
        val seen = store.storiesSeenBy(me, rows.map { it.id })
        return json(JSONObject().put("items", JSONArray(rows.map { storyJson(it, me, it.id in seen) })))
    }

    private fun createStory(me: Int, r: Req): Resp {
        val body = bodyJson(r) ?: return error(400, "Нужен JSON")
        val text = body.optString("text").take(300)
        val mediaArr = body.optJSONObject("media")?.let { JSONArray().put(it) }
        val media = cleanMedia(me, mediaArr, 1) ?: return error(422, "Загрузка не закончена")
        if (text.isBlank() && media.length() == 0) return error(400, "Пустая история")
        val clean = JSONObject().put("text", text).put("bg", body.optInt("bg")).put("seed", body.optInt("seed"))
            .put("media", if (media.length() > 0) media.getJSONObject(0) else JSONObject.NULL)
        val now = clock()
        val row = store.createStory(me, now, now + STORY_TTL, clean.toString(), body.optBoolean("close"))
        return json(storyJson(row, me, false), 201)
    }

    // ── Звонки (LiveKit) ─────────────────────────────────────────────

    /** Звонок на двоих: живёт в памяти сервера (перезапуск — звонки обрываются). */
    private class CallRow(val id: Long, val caller: Int, val callee: Int, val video: Boolean, val created: Long) {
        @Volatile var state = "ringing"
        /** Разговор идёт: телефоны отмечаются (alive) — пропали надолго, значит, звонок оборвался. */
        @Volatile var lastSeen = created
    }

    private val calls = ConcurrentHashMap<Long, CallRow>()
    private val lastSentAt = HashMap<Int, Long>()
    /** Номера звонков, эфиров и их комментариев: от времени запуска — после перезапуска не повторяются. */
    private val callSeq = java.util.concurrent.atomic.AtomicLong(clock() * 1000)

    private fun nextCallId(): Long = callSeq.incrementAndGet()

    /** Звонит, пока не ответили; дольше RING_MS — пропущенный. */
    private fun CallRow.ringing(now: Long) = state == "ringing" && now - created < RING_MS

    private fun noLiveKit() = error(503, "Звонки и эфиры на сервере не настроены")

    private fun callAnswer(c: CallRow, me: Int): JSONObject {
        val lk = liveKit!!
        val room = "call-${c.id}"
        return JSONObject().put("id", c.id).put("url", lk.url).put("room", room)
            .put("token", lk.token(me, store.user(me)?.name.orEmpty(), room, publish = true, now = clock()))
            .put("video", c.video)
    }

    /** Можно ли звонить: не заблокированы, у собеседника звонки «от всех» или «от друзей» (и я — его друг). */
    private fun callAllowed(me: Int, to: UserRow): String? {
        if (to.banned || store.blockedEither(me, to.id)) return "Нельзя позвонить"
        val privacy = runCatching { JSONObject(to.profile.ifEmpty { "{}" }).optJSONObject("privacy") }.getOrNull()
        return when (privacy?.optString("calls")) {
            "Nobody" -> "Человек не принимает звонки"
            "Following" -> if (store.follow(to.id, me)?.accepted == true) null else "Звонить можно только друзьям"
            else -> null
        }
    }

    private fun startCall(me: Int, r: Req): Resp {
        if (liveKit == null) return noLiveKit()
        val body = bodyJson(r) ?: return error(400, "Нужен JSON")
        val to = store.user(body.optInt("to"))?.takeIf { it.id != me } ?: return error(404, "Нет такого человека")
        callAllowed(me, to)?.let { return error(403, it) }
        val now = clock()
        // Занят — уже звонит или разговаривает (зависшие «разговоры» дольше суток не считаются)
        val busy = calls.values.any { c ->
            (c.caller == to.id || c.callee == to.id || c.caller == me || c.callee == me) &&
                (c.ringing(now) || (c.state == "active" && now - c.lastSeen < CALL_ALIVE_MS))
        }
        if (busy) return error(409, "Занято")
        calls.values.removeIf { it.state == "ended" || (it.state == "ringing" && now - it.created > RING_MS * 4) }
        val c = CallRow(nextCallId(), me, to.id, body.optBoolean("video"), now)
        calls[c.id] = c
        event(to.id, JSONObject().put("type", "call").put("id", c.id).put("state", "ringing").put("from", me).put("video", c.video)
            .apply { authorInfo(me)?.let { put("user", it) } })
        notify(to.id, me, mapOf("type" to "call", "callId" to c.id.toString(), "video" to if (c.video) "1" else "0"))
        return json(callAnswer(c, me), 201)
    }

    /** Кто мне сейчас звонит (открыли приложение по пушу — звонок на экран). */
    private fun ringingCalls(me: Int): Resp {
        val now = clock()
        val items = calls.values.filter { it.callee == me && it.ringing(now) && !store.blockedEither(me, it.caller) }.map { c ->
            JSONObject().put("id", c.id).put("from", c.caller).put("video", c.video).put("createdAt", c.created)
                .apply { authorInfo(c.caller)?.let { put("user", it) } }
        }
        return json(JSONObject().put("items", JSONArray(items)))
    }

    /** accept / decline — тот, кому звонят; end — любой из двоих. */
    private fun callAction(me: Int, id: Long?, action: String): Resp {
        if (liveKit == null) return noLiveKit()
        val c = id?.let(calls::get)?.takeIf { it.caller == me || it.callee == me } ?: return error(404, "Нет такого звонка")
        val now = clock()
        val other = if (c.caller == me) c.callee else c.caller
        fun tell(state: String) = event(other, JSONObject().put("type", "call").put("id", c.id).put("state", state).put("from", me).put("video", c.video))
        return when (action) {
            "accept" -> {
                if (c.callee != me) return error(403, "Звонят не вам")
                if (!c.ringing(now)) return error(410, "Звонок уже закончился")
                c.state = "active"
                c.lastSeen = now
                tell("accepted")
                json(callAnswer(c, me))
            }
            "decline" -> {
                if (c.callee != me) return error(403, "Звонят не вам")
                if (c.state != "ended") { c.state = "ended"; tell("declined") }
                calls.remove(c.id)
                liveKit.deleteRoom("call-${c.id}")
                empty()
            }
            "alive" -> {
                if (c.state == "active") c.lastSeen = now
                empty()
            }
            "end" -> {
                if (c.state == "ringing" && c.caller == me) {
                    // Не дождался ответа — у собеседника пропущенный
                    tell("cancelled")
                    notify(other, me, mapOf("type" to "missed_call", "callId" to c.id.toString(), "video" to if (c.video) "1" else "0"))
                } else if (c.state != "ended") tell("ended")
                c.state = "ended"
                calls.remove(c.id)
                // Комната закрывается: кто бы там ни остался — отключается
                liveKit.deleteRoom("call-${c.id}")
                empty()
            }
            else -> error(404, "Нет такого действия")
        }
    }

    // ── Эфиры (LiveKit) ──────────────────────────────────────────────

    private class LiveRow(val id: Long, val host: Int, val title: String, val friendsOnly: Boolean, val started: Long) {
        val viewers: MutableSet<Int> = ConcurrentHashMap.newKeySet()
        @Volatile var hearts = 0
    }

    private val livesById = ConcurrentHashMap<Long, LiveRow>()
    private val liveThrottle = ConcurrentHashMap<String, Long>()

    /**
     * Человек больше не может звонить и смотреть (бан, удаление аккаунта):
     * его эфиры и звонки кончаются, комнаты LiveKit закрываются.
     */
    private fun endEverythingOf(userId: Int) {
        livesById.values.filter { it.host == userId }.forEach(::finishLive)
        livesById.values.forEach { l -> if (l.viewers.remove(userId)) liveKit?.removeParticipant("live-${l.id}", userId) }
        calls.values.filter { it.caller == userId || it.callee == userId }.forEach { c ->
            val other = if (c.caller == userId) c.callee else c.caller
            if (c.state != "ended") event(other, JSONObject().put("type", "call").put("id", c.id).put("state", "ended").put("from", userId).put("video", c.video))
            c.state = "ended"
            calls.remove(c.id)
            liveKit?.deleteRoom("call-${c.id}")
        }
    }

    /** Перестали дружить: из эфиров «для друзей» ведущего — вон. */
    private fun leaveFriendsLives(host: Int, viewer: Int) {
        for (l in livesById.values) {
            if (l.host == host && l.friendsOnly && store.follow(viewer, host)?.accepted != true && l.viewers.remove(viewer)) {
                liveKit?.removeParticipant("live-${l.id}", viewer)
            }
        }
    }

    /** Заблокировали: из эфиров друг друга — вон (и из комнат LiveKit). */
    private fun separateInLives(a: Int, b: Int) {
        for (l in livesById.values) {
            if (l.host == a && l.viewers.remove(b)) liveKit?.removeParticipant("live-${l.id}", b)
            if (l.host == b && l.viewers.remove(a)) liveKit?.removeParticipant("live-${l.id}", a)
        }
    }

    /** Эфир идёт не дольше LIVE_MAX_MS: ведущий пропал (сел телефон) — эфир сам кончится. */
    private fun liveRows(): List<LiveRow> {
        val now = clock()
        livesById.values.removeIf { now - it.started > LIVE_MAX_MS }
        return livesById.values.toList()
    }

    /** Видит ли эфир: не заблокированы, профиль открыт или подписан; «для друзей» — только подписчикам. */
    private fun liveVisible(me: Int, l: LiveRow): Boolean {
        if (l.host == me) return true
        if (!canSee(me, l.host)) return false
        return !l.friendsOnly || store.follow(me, l.host)?.accepted == true
    }

    private fun liveJson(l: LiveRow): JSONObject = JSONObject().put("id", l.id).put("host", l.host).put("title", l.title)
        .put("startedAt", l.started).put("viewers", l.viewers.size).put("hearts", l.hearts).put("friendsOnly", l.friendsOnly)
        .apply { authorInfo(l.host)?.let { put("authorInfo", it) } }

    private fun liveToken(l: LiveRow, me: Int): JSONObject {
        val lk = liveKit!!
        val room = "live-${l.id}"
        return JSONObject().put("id", l.id).put("url", lk.url).put("room", room)
            .put("token", lk.token(me, store.user(me)?.name.orEmpty(), room, publish = l.host == me, now = clock()))
            .put("live", liveJson(l))
    }

    /** Кому сказать об эфире: подписчики ведущего (и зрители — о конце). */
    private fun liveAudience(l: LiveRow): List<Int> = (store.followers(l.host) + l.viewers).distinct().filter { it != l.host && liveVisible(it, l) }

    private fun lives(me: Int): Resp =
        json(JSONObject().put("items", JSONArray(liveRows().filter { it.host != me && liveVisible(me, it) }.sortedByDescending { it.started }.map(::liveJson))))

    private fun startLive(me: Int, r: Req): Resp {
        if (liveKit == null) return noLiveKit()
        val body = bodyJson(r) ?: return error(400, "Нужен JSON")
        val title = body.optString("title").trim().take(80)
        if (title.isEmpty()) return error(400, "Нужно название")
        // Свой прежний эфир (не закончился — например, упало приложение) — закончить
        liveRows().filter { it.host == me }.forEach { finishLive(it) }
        val l = LiveRow(nextCallId(), me, title, body.optBoolean("friendsOnly"), clock())
        livesById[l.id] = l
        val o = JSONObject().put("type", "live").put("id", l.id).put("state", "started").put("live", liveJson(l))
        for (u in liveAudience(l)) {
            event(u, o)
            notify(u, me, mapOf("type" to "live", "liveId" to l.id.toString(), "title" to title))
        }
        return json(liveToken(l, me), 201)
    }

    private fun finishLive(l: LiveRow) {
        livesById.remove(l.id)
        liveKit?.deleteRoom("live-${l.id}")
        val o = JSONObject().put("type", "live").put("id", l.id).put("state", "ended")
        for (u in liveAudience(l)) event(u, o)
    }

    private fun endLive(me: Int, id: Long?): Resp {
        val l = id?.let(livesById::get)?.takeIf { it.host == me } ?: return error(404, "Нет такого эфира")
        finishLive(l)
        return empty()
    }

    /** Зрителю — о числе зрителей, сердечках и комментариях: ведущему и всем, кто смотрит. */
    private fun liveRoom(l: LiveRow): List<Int> = (l.viewers + l.host).distinct()

    private fun liveAction(me: Int, id: Long?, action: String, r: Req): Resp {
        val l = id?.let { liveRows(); livesById[it] }?.takeIf { liveVisible(me, it) } ?: return error(404, "Эфир закончился")
        fun counts() = JSONObject().put("type", "live").put("id", l.id).put("state", "counts").put("viewers", l.viewers.size).put("hearts", l.hearts)
        // Сердечки и комментарии — только тем, кто в эфире, и не чаще, чем раз в minMs
        fun tooFast(kind: String, minMs: Long): Boolean {
            val key = "$kind:${l.id}:$me"
            val now = clock()
            val last = liveThrottle[key]
            if (last != null && now - last < minMs) return true
            liveThrottle[key] = now
            if (liveThrottle.size > 10_000) liveThrottle.entries.removeIf { now - it.value > 60_000 }
            return false
        }
        val inside = l.host == me || me in l.viewers
        return when (action) {
            "join" -> {
                if (liveKit == null) return noLiveKit()
                if (l.host != me && l.viewers.add(me)) for (u in liveRoom(l)) event(u, counts())
                json(liveToken(l, me))
            }
            "leave" -> {
                if (l.viewers.remove(me)) for (u in liveRoom(l)) event(u, counts())
                empty()
            }
            "heart" -> {
                if (!inside) return error(403, "Сначала откройте эфир")
                if (tooFast("h", 150)) return empty()
                l.hearts++
                for (u in liveRoom(l)) event(u, counts())
                empty()
            }
            "comments" -> {
                if (!inside) return error(403, "Сначала откройте эфир")
                val text = bodyJson(r)?.optString("text").orEmpty().trim().take(200)
                if (text.isEmpty()) return error(400, "Пустой комментарий")
                if (tooFast("c", 1000)) return json(JSONObject().put("error", "Слишком часто"), 429, mapOf("Retry-After" to "1"))
                val u = store.user(me) ?: return error(404, "Нет")
                val c = JSONObject().put("id", nextCallId()).put("author", me).put("name", u.name).put("hue", u.hue.toDouble()).put("text", text).put("at", clock())
                val o = JSONObject().put("type", "live_comment").put("id", l.id).put("comment", c)
                // Кто заблокирован (в любую сторону) — тот этого комментария не видит
                for (to in liveRoom(l)) if (to == me || !store.blockedEither(me, to)) event(to, o)
                json(c, 201)
            }
            else -> error(404, "Нет такого действия")
        }
    }

    // ── Модерация ────────────────────────────────────────────────────

    /**
     * Заблокировать: подписки в обе стороны снимаются, друг друга не видно
     * (записи, истории, комментарии, поиск), написать нельзя.
     */
    private fun block(me: Int, target: Int?, method: String): Resp {
        val u = target?.let(store::user) ?: return error(404, "Нет такого человека")
        if (u.id == me) return error(400, "Это вы")
        when (method) {
            "PUT" -> {
                store.setBlock(me, u.id, true)
                store.removeFollow(me, u.id)
                store.removeFollow(u.id, me)
                store.setCloseFriends(me, store.closeFriends(me) - u.id)
                separateInLives(me, u.id)
            }
            "DELETE" -> store.setBlock(me, u.id, false)
            else -> return error(405, "PUT или DELETE")
        }
        return empty()
    }

    private val REPORT_KINDS = setOf("post", "comment", "story", "prism", "message", "person")

    /** Жалоба — модераторам (не больше 100 в сутки от одного человека). */
    private fun createReport(me: Int, r: Req): Resp {
        val body = bodyJson(r) ?: return error(400, "Нужен JSON")
        val kind = body.optString("kind")
        if (kind !in REPORT_KINDS) return error(400, "kind: " + REPORT_KINDS.joinToString())
        val today = store.reports(null, 500).count { it.reporter == me && clock() - it.created < 86_400_000L }
        if (today >= 100) return json(JSONObject().put("error", "Слишком много жалоб"), 429, mapOf("Retry-After" to "3600"))
        val target = body.optLong("target")
        var preview = body.optString("preview").take(300)
        // Автора сервер определяет сам. Чего проверить нельзя (PRISM пока на телефонах) —
        // автор «со слов», и заблокировать его по такой жалобе модератор не сможет
        var author = 0
        when (kind) {
            "post" -> store.post(target)?.takeIf { it.kind == "post" }?.let { author = it.author }
            "prism" -> store.post(target)?.takeIf { it.kind == "prism" }?.let { author = it.author }
            "comment" -> store.comment(target)?.let { author = it.author }
            "story" -> store.story(target)?.let { author = it.author }
            "person" -> author = target.toInt()
            "message" -> {
                // Сообщение — по переписке, автору и времени сервера; жалуется участник
                val chatId = body.optInt("chat")
                val m = if (store.members(chatId).any { it.userId == me }) store.messageAt(chatId, body.optInt("author"), body.optLong("sentAt")) else null
                if (m != null) {
                    author = m.author
                    val o = runCatching { JSONObject(m.body) }.getOrNull()
                    if (o != null && !o.optBoolean("secret")) preview = o.optString("text").take(300)
                }
            }
        }
        val verified = author != 0
        if (!verified) author = body.optInt("author")
        val row = store.createReport(ReportRow(
            0, me, kind, target, author, body.optString("reason").take(40).ifEmpty { "other" },
            body.optString("note").take(500), preview, clock(), status = if (verified) "open" else "open-unverified",
        ))
        return json(JSONObject().put("id", row.id), 201)
    }

    private fun adminReports(status: String?): Resp {
        val rows = if (status == "open") (store.reports("open", 200) + store.reports("open-unverified", 200)).sortedByDescending { it.id }
        else store.reports(status, 400)
        val items = rows.map { rep ->
            val author = store.user(rep.author)
            val reporter = store.user(rep.reporter)
            // Что сейчас на сервере — текст записи или комментария, если они ещё есть
            val current = when (rep.kind) {
                "post" -> store.post(rep.target)?.body?.let { runCatching { JSONObject(it).optString("text") }.getOrNull() }
                "prism" -> store.post(rep.target)?.body?.let { runCatching { JSONObject(it).optString("caption") }.getOrNull() }
                "comment" -> store.comment(rep.target)?.body?.let { runCatching { JSONObject(it).optString("text") }.getOrNull() }
                "story" -> store.story(rep.target)?.body?.let { runCatching { JSONObject(it).optString("text") }.getOrNull() }
                else -> null
            }
            JSONObject().put("id", rep.id).put("kind", rep.kind).put("target", rep.target).put("reason", rep.reason)
                .put("note", rep.note).put("preview", rep.preview).put("current", current ?: JSONObject.NULL)
                .put("created", rep.created).put("status", if (rep.status == "open-unverified") "open" else rep.status)
                .put("verified", rep.status != "open-unverified")
                .put("author", JSONObject().put("id", rep.author).put("login", author?.login ?: "—").put("name", author?.name ?: "удалён").put("banned", author?.banned ?: false))
                .put("reporter", reporter?.login ?: "—")
        }
        return json(JSONObject().put("items", JSONArray(items)))
    }

    /** dismiss — оставить; remove — удалить то, на что жалоба; ban — удалить и заблокировать автора. */
    private fun resolveReport(id: Long, action: String): Resp {
        val rep = store.report(id) ?: return error(404, "Нет такой жалобы")
        when (action) {
            "dismiss" -> store.setReportStatus(id, "dismissed")
            "remove", "ban" -> {
                if (action == "ban" && rep.status == "open-unverified") return error(400, "Автор не подтверждён — заблокировать нельзя")
                when (rep.kind) {
                    "post", "prism" -> store.post(rep.target)?.let { purgeMedia(it.body); store.deletePost(it.id) }
                    "comment" -> store.comment(rep.target)?.let { purgeMedia(it.body); store.deleteComment(it.id) }
                    "story" -> store.story(rep.target)?.let { purgeMedia(it.body); store.deleteStory(it.id) }
                }
                if (action == "ban") store.user(rep.author)?.let { u ->
                    store.updateUser(u.copy(banned = true))
                    store.devices(u.id).forEach { store.deleteDevice(it.id) }
                    endEverythingOf(u.id)
                    hub.kick(u.id)
                }
                store.setReportStatus(id, if (action == "ban") "banned" else "removed")
            }
            else -> return error(400, "action: dismiss, remove, ban")
        }
        return empty()
    }

    /**
     * Файлы удалённого содержимого (фото и видео записи, истории,
     * комментария): ссылки на них больше не работают ни у кого.
     */
    private fun purgeMedia(body: String) {
        val o = runCatching { JSONObject(body) }.getOrNull() ?: return
        val paths = ArrayList<String>()
        o.optJSONArray("media")?.let { a -> for (i in 0 until a.length()) a.optJSONObject(i)?.optString("path")?.let(paths::add) }
        o.optJSONObject("media")?.optString("path")?.let(paths::add)
        o.optJSONObject("video")?.optString("path")?.let(paths::add)
        o.optJSONObject("cover")?.optString("path")?.let(paths::add)
        o.optJSONObject("sticker")?.optString("path")?.let(paths::add)
        paths.filter { it.contains("/v1/uploads/") }.map { it.substringAfterLast('/') }.forEach { id ->
            store.deleteUpload(id)
            fileOf(id).delete()
        }
    }

    /** Удалить аккаунт: всё, что человек выложил, и его файлы. Нужен пароль. */
    private fun deleteMe(me: Int, r: Req): Resp {
        val u = store.user(me) ?: return error(404, "Нет")
        if (tooManyFailures("pw:$me")) return json(JSONObject().put("error", "Слишком много попыток"), 429, mapOf("Retry-After" to "900"))
        val password = bodyJson(r)?.optString("password").orEmpty()
        if (!Crypto.checkPassword(password, u.salt, u.passHash)) {
            failed("pw:$me")
            return error(403, "Пароль не подходит")
        }
        // Свои сообщества — с записями участников и их файлами
        store.communitiesOf(me).filter { it.owner == me }.forEach(::purgeCommunity)
        endEverythingOf(me)
        val files = store.uploadsOf(me).map { it.id }
        store.deleteUser(me)
        // Файлы — после базы: не вышло стереть из базы — файлы целы
        files.forEach { fileOf(it).delete() }
        hub.kick(me)
        return empty()
    }

    // ── Живой канал и пуши ───────────────────────────────────────────

    private fun event(userId: Int, o: JSONObject) = hub.send(userId, o.toString())

    /**
     * Пуш человеку на все его телефоны: факты (кто, что), текст — на
     * телефоне. Отправляется в фоне; токен, который FCM больше не знает, забывается.
     */
    fun notify(userId: Int, actorId: Int, data: Map<String, String>) {
        if (pusher === NoPush) return
        val tokens = store.devices(userId).map { it.pushToken }.filter { it.isNotEmpty() }.distinct()
        if (tokens.isEmpty()) return
        val actor = store.user(actorId)
        val full = data + mapOf("actorId" to actorId.toString(), "actor" to (actor?.name ?: ""))
        background(Runnable {
            for (t in tokens) {
                val alive = runCatching { pusher.push(t, full) }.getOrDefault(true)
                if (!alive) store.clearPushToken(t)
            }
        })
    }

    // ── Загрузки (tus 1.0: creation, termination) ───────────────────

    private fun fileOf(id: String) = File(uploadsDir, id.filter { it.isLetterOrDigit() || it == '-' || it == '_' })

    private fun createUpload(me: Int, r: Req): Resp {
        if (r.header("Tus-Resumable") != TUS) return empty(412, mapOf("Tus-Version" to TUS))
        val length = r.header("Upload-Length")?.toLongOrNull() ?: return error(400, "Нужен Upload-Length")
        if (length < 0 || length > MAX_UPLOAD) return error(413, "Файл больше 2 ГБ")
        val id = Crypto.randomToken(12)
        store.createUpload(UploadRow(id, me, length, 0, r.header("Upload-Metadata").orEmpty().take(1000), clock()))
        fileOf(id).writeBytes(ByteArray(0))
        return empty(201, mapOf("Location" to "/v1/uploads/$id", "Tus-Resumable" to TUS))
    }

    private fun metaType(meta: String): String? = meta.split(',').map { it.trim().split(' ') }
        .firstOrNull { it.firstOrNull() == "filetype" }?.getOrNull(1)
        ?.let { runCatching { String(Base64.getDecoder().decode(it)) }.getOrNull() }
        ?.takeIf { Regex("^[a-z]+/[a-z0-9.+-]+$").matches(it) }

    private fun upload(me: Int, id: String, r: Req): Resp {
        val up = store.upload(id) ?: return error(404, "Нет такой загрузки")
        val tus = mapOf("Tus-Resumable" to TUS)
        if (r.method == "GET") {
            // Скачать может любой вошедший: так фото записи видят все, кому она видна;
            // файлы секретных переписок здесь — шифротекст
            if (up.offset != up.length) return error(409, "Загрузка не закончена")
            // Тип файла называет сам загрузивший: браузер не должен исполнять его как страницу
            // того же адреса, что и /admin (text/html, SVG со скриптом)
            val safe = mapOf("X-Content-Type-Options" to "nosniff", "Content-Security-Policy" to "sandbox; default-src 'none'")
            return Resp(200, safe + ("Cache-Control" to "private, max-age=31536000, immutable"), file = fileOf(id), contentType = metaType(up.meta) ?: "application/octet-stream")
        }
        if (up.owner != me) return error(403, "Не ваша загрузка")
        return when (r.method) {
            "HEAD" -> empty(200, tus + mapOf("Upload-Offset" to up.offset.toString(), "Upload-Length" to up.length.toString(), "Cache-Control" to "no-store"))
            "PATCH" -> {
                if (r.header("Content-Type")?.startsWith("application/offset+octet-stream") != true) return error(415, "Нужен application/offset+octet-stream")
                val offset = r.header("Upload-Offset")?.toLongOrNull() ?: return error(400, "Нужен Upload-Offset")
                synchronized(lock) {
                    val cur = store.upload(id) ?: return error(404, "Нет")
                    if (offset != cur.offset) return empty(409, tus)
                    val bytes = r.body ?: ByteArray(0)
                    if (cur.offset + bytes.size > cur.length) return error(400, "Больше заявленного")
                    RandomAccessFile(fileOf(id), "rw").use { f -> f.seek(cur.offset); f.write(bytes) }
                    val next = cur.offset + bytes.size
                    store.setUploadOffset(id, next)
                    empty(204, tus + ("Upload-Offset" to next.toString()))
                }
            }
            "DELETE" -> {
                fileOf(id).delete()
                store.deleteUpload(id)
                empty(204, tus)
            }
            else -> error(405, "HEAD, PATCH, GET или DELETE")
        }
    }
}
