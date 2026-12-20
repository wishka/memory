package ru.wishka.memory.server

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.nio.file.Files
import java.security.KeyPairGenerator
import java.security.Signature
import java.util.Base64

/** Подписки, «Интересное», комментарии, истории, пуши. PgSocialTest — то же на PostgreSQL. */
open class SocialTest {
    private var now = 1_700_000_000_000L
    private val dir = Files.createTempDirectory("memory-social").toFile()
    protected open fun newStore(): Store = MemoryStore()

    /** Пуши в тесте: кому что ушло; токен "dead" — как будто приложение удалили. */
    private class FakePusher : Pusher {
        val sent = mutableListOf<Pair<String, Map<String, String>>>()
        override fun push(token: String, data: Map<String, String>): Boolean {
            sent += token to data
            return token != "dead"
        }
    }

    private val pusher = FakePusher()
    private val store by lazy { newStore() }
    private val core by lazy { Core(store, dir, Hub(), pusher, { it.run() }) { now } }

    private class Inbox : Hub.Peer {
        val frames = mutableListOf<JSONObject>()
        override fun send(text: String) { frames += JSONObject(text) }
        fun of(type: String) = frames.filter { it.optString("type") == type }
    }

    private fun call(method: String, path: String, token: String? = null, body: Any? = null, query: Map<String, String> = emptyMap()): Resp {
        val h = HashMap<String, String>()
        if (token != null) h["Authorization"] = "Bearer $token"
        return core.handle(Req(method, path, query, h, body?.toString()?.toByteArray()))
    }

    private data class Who(val id: Int, val access: String)

    private fun register(login: String): Who {
        val o = call("POST", "/v1/auth/register", body = JSONObject().put("login", login).put("password", "secret1").put("name", login.replaceFirstChar { it.uppercase() })).json()
        return Who(o.getJSONObject("user").getInt("id"), o.getString("access"))
    }

    private fun closeProfile(w: Who, closed: Boolean = true) =
        call("PUT", "/v1/me", w.access, JSONObject().put("name", "x").put("privacy", JSONObject().put("closedProfile", closed)))

    private fun items(r: Resp): JSONArray = r.json().getJSONArray("items")

    private fun post(w: Who, text: String): Long {
        now += 1000
        return call("POST", "/v1/posts", w.access, JSONObject().put("text", text)).json().getLong("id")
    }

    @Test
    fun followOpenAndClosedProfiles() {
        val a = register("anna")
        val b = register("boris")
        val c = register("clara")
        val boxA = Inbox().also { core.hub.join(a.id, it) }
        val boxC = Inbox().also { core.hub.join(c.id, it) }
        post(a, "Анна")
        post(c, "Клара")
        closeProfile(c)

        // Открытый профиль — сразу подписка
        assertEquals("following", call("PUT", "/v1/users/${a.id}/follow", b.access).json().getString("state"))
        assertEquals("follow", boxA.of("follow").single().getString("state"))
        assertEquals(1, items(call("GET", "/v1/feed", b.access)).length())
        assertEquals("following", call("GET", "/v1/users/${a.id}", b.access).json().getString("followState"))
        assertEquals(1, call("GET", "/v1/users/${a.id}", b.access).json().getInt("followers"))

        // Закрытый — заявка; записи и «Интересное» закрыты
        assertEquals("requested", call("PUT", "/v1/users/${c.id}/follow", b.access).json().getString("state"))
        assertEquals("request", boxC.of("follow").single().getString("state"))
        assertEquals(403, call("GET", "/v1/users/${c.id}/posts", b.access).code)
        assertEquals(0, items(call("GET", "/v1/explore", b.access)).length())
        assertEquals(b.id, items(call("GET", "/v1/me/requests", c.access)).getJSONObject(0).getInt("id"))

        // Приняла — Борис узнаёт, лента открывается
        val boxB = Inbox().also { core.hub.join(b.id, it) }
        assertEquals(204, call("POST", "/v1/me/requests/${b.id}/accept", c.access).code)
        assertEquals("accepted", boxB.of("follow").single().getString("state"))
        assertEquals(2, items(call("GET", "/v1/feed", b.access)).length())
        assertEquals(200, call("GET", "/v1/users/${c.id}/posts", b.access).code)
        assertEquals(listOf(a.id, c.id), items(call("GET", "/v1/me/following", b.access)).let { arr -> (0 until arr.length()).map { arr.getJSONObject(it).getInt("id") } })

        // Убрать подписчика, отписаться
        assertEquals(204, call("DELETE", "/v1/me/followers/${b.id}", c.access).code)
        assertEquals(403, call("GET", "/v1/users/${c.id}/posts", b.access).code)
        assertEquals("none", call("DELETE", "/v1/users/${a.id}/follow", b.access).json().getString("state"))
        assertEquals(0, items(call("GET", "/v1/feed", b.access)).length())
        assertEquals(400, call("PUT", "/v1/users/${b.id}/follow", b.access).code)
    }

    @Test
    fun openingProfileAcceptsRequests() {
        val b = register("boris")
        val c = register("clara")
        closeProfile(c)
        call("PUT", "/v1/users/${c.id}/follow", b.access)
        val d = register("dina")
        call("PUT", "/v1/users/${c.id}/follow", d.access)
        call("DELETE", "/v1/me/requests/${d.id}", c.access)
        assertEquals("none", call("GET", "/v1/users/${c.id}", d.access).json().getString("followState"))
        closeProfile(c, closed = false)
        assertEquals("following", call("GET", "/v1/users/${c.id}", b.access).json().getString("followState"))
        assertEquals(0, items(call("GET", "/v1/me/requests", c.access)).length())
    }

    @Test
    fun acceptingRequestMakesMutualFriends() {
        val a = register("anna")
        val b = register("boris")
        closeProfile(a)
        closeProfile(b)
        // Анна просит Бориса; Борис принимает и подписывается в ответ — у закрытой Анны это не новая заявка
        assertEquals("requested", call("PUT", "/v1/users/${b.id}/follow", a.access).json().getString("state"))
        call("POST", "/v1/me/requests/${a.id}/accept", b.access)
        assertEquals("following", call("PUT", "/v1/users/${a.id}/follow", b.access).json().getString("state"))
        assertEquals(0, items(call("GET", "/v1/me/requests", a.access)).length())
        assertEquals(200, call("GET", "/v1/users/${a.id}/posts", b.access).code)
        // Чужому закрытому — комментарий не лайкнуть
        val postId = post(a, "Закрытое")
        val cid = call("POST", "/v1/posts/$postId/comments", b.access, JSONObject().put("text", "Ок")).json().getLong("id")
        assertTrue(cid >= 10_000_001)
        val d = register("dina")
        assertEquals(403, call("PUT", "/v1/comments/$cid/like", d.access).code)
    }

    @Test
    fun commentsWithRightsAndCounts() {
        val a = register("anna")
        val b = register("boris")
        val boxA = Inbox().also { core.hub.join(a.id, it) }
        val postId = post(a, "Горы")
        call("PUT", "/v1/users/${a.id}/follow", b.access)

        val c1 = call("POST", "/v1/posts/$postId/comments", b.access, JSONObject().put("text", "Красиво!"))
        assertEquals(201, c1.code)
        assertEquals(b.id, c1.json().getInt("author"))
        assertEquals("Boris", c1.json().getJSONObject("authorInfo").getString("name"))
        assertEquals("Красиво!", boxA.of("comment").single().getJSONObject("comment").getString("text"))
        call("POST", "/v1/posts/$postId/comments", a.access, JSONObject().put("text", "Спасибо").put("replyTo", "Boris"))
        call("POST", "/v1/posts/$postId/comments", b.access, JSONObject().put("text", "Где это?"))
        assertEquals(400, call("POST", "/v1/posts/$postId/comments", b.access, JSONObject().put("text", "  ")).code)

        // Под записью в ленте — счётчик и два последних
        val inFeed = items(call("GET", "/v1/feed", b.access)).getJSONObject(0)
        assertEquals(3, inFeed.getInt("comments"))
        assertEquals(listOf("Спасибо", "Где это?"), inFeed.getJSONArray("commentList").let { arr -> (0 until arr.length()).map { arr.getJSONObject(it).getString("text") } })

        // Все — страницами, по порядку
        val p1 = call("GET", "/v1/posts/$postId/comments", b.access, query = mapOf("limit" to "2")).json()
        assertEquals("Красиво!", p1.getJSONArray("items").getJSONObject(0).getString("text"))
        val p2 = call("GET", "/v1/posts/$postId/comments", b.access, query = mapOf("limit" to "2", "cursor" to p1.getString("next"))).json()
        assertEquals("Где это?", p2.getJSONArray("items").getJSONObject(0).getString("text"))

        // «Нравится» комментарию
        val cid = c1.json().getLong("id")
        call("PUT", "/v1/comments/$cid/like", a.access)
        val first = items(call("GET", "/v1/posts/$postId/comments", a.access)).getJSONObject(0)
        assertEquals(1, first.getInt("likes"))
        assertTrue(first.getBoolean("liked"))

        // Удалить: свой — можно, чужой — только автор записи
        val c3 = items(call("GET", "/v1/posts/$postId/comments", b.access)).getJSONObject(2).getLong("id")
        val stranger = register("clara")
        assertEquals(403, call("DELETE", "/v1/comments/$c3", stranger.access).code)
        assertEquals(204, call("DELETE", "/v1/comments/$c3", a.access).code)
        assertEquals(204, call("DELETE", "/v1/comments/$cid", b.access).code)
        assertEquals(1, items(call("GET", "/v1/posts/$postId/comments", b.access)).length())

        // Выключенные комментарии — только автору
        call("PATCH", "/v1/posts/$postId", a.access, JSONObject().put("commentsOff", true))
        assertEquals(403, call("POST", "/v1/posts/$postId/comments", b.access, JSONObject().put("text", "?")).code)
        assertEquals(201, call("POST", "/v1/posts/$postId/comments", a.access, JSONObject().put("text", "Закрываю")).code)

        // Закрытый профиль: посторонний не комментирует
        closeProfile(a)
        assertEquals(403, call("POST", "/v1/posts/$postId/comments", stranger.access, JSONObject().put("text", "?")).code)
        assertEquals(403, call("GET", "/v1/posts/$postId/comments", stranger.access).code)
    }

    @Test
    fun storiesForFollowersAndCloseFriends() {
        val a = register("anna")
        val b = register("boris")
        val c = register("clara")
        call("PUT", "/v1/users/${a.id}/follow", b.access)
        call("PUT", "/v1/users/${a.id}/follow", c.access)
        assertEquals(400, call("POST", "/v1/stories", a.access, JSONObject().put("text", " ")).code)
        val s1 = call("POST", "/v1/stories", a.access, JSONObject().put("text", "Утро").put("bg", 2)).json()
        assertEquals(a.id, s1.getInt("author"))
        assertEquals(2, s1.getInt("bg"))
        now += 1000
        call("PUT", "/v1/me/close-friends", a.access, JSONObject().put("ids", JSONArray(listOf(b.id))))
        call("POST", "/v1/stories", a.access, JSONObject().put("text", "Для своих").put("close", true))

        assertEquals(2, items(call("GET", "/v1/stories", b.access)).length())
        assertEquals(1, items(call("GET", "/v1/stories", c.access)).length())
        // Не подписан — не видно
        val d = register("dina")
        assertEquals(0, items(call("GET", "/v1/stories", d.access)).length())
        assertEquals(403, call("POST", "/v1/stories/${s1.getLong("id")}/view", d.access).code)

        // Просмотр: зрителю — «просмотрено», автору — кто смотрел
        call("POST", "/v1/stories/${s1.getLong("id")}/view", b.access, JSONObject().put("liked", true))
        assertTrue(items(call("GET", "/v1/stories", b.access)).getJSONObject(0).getBoolean("seen"))
        assertEquals(0, items(call("GET", "/v1/stories", b.access)).getJSONObject(0).getJSONArray("views").length())
        val own = items(call("GET", "/v1/stories", a.access)).getJSONObject(0)
        assertEquals(b.id, own.getJSONArray("views").getJSONObject(0).getInt("user"))
        assertTrue(own.getJSONArray("views").getJSONObject(0).getBoolean("liked"))

        // Удалить может только автор; через сутки исчезают сами
        assertEquals(403, call("DELETE", "/v1/stories/${s1.getLong("id")}", b.access).code)
        assertEquals(204, call("DELETE", "/v1/stories/${s1.getLong("id")}", a.access).code)
        assertEquals(1, items(call("GET", "/v1/stories", b.access)).length())
        now += Core.STORY_TTL
        // Токен доступа за сутки истёк — войти заново
        val again = call("POST", "/v1/auth/login", body = JSONObject().put("login", "boris").put("password", "secret1")).json().getString("access")
        assertEquals(0, items(call("GET", "/v1/stories", again)).length())
    }

    @Test
    fun pushesGoToOfflinePhones() {
        val a = register("anna")
        val b = register("boris")
        assertEquals(204, call("PUT", "/v1/devices/current/push", b.access, JSONObject().put("token", "tok-b")).code)
        val chat = call("POST", "/v1/chats/direct", a.access, JSONObject().put("user", b.id)).json().getInt("id")

        call("POST", "/v1/chats/$chat/messages", a.access, JSONObject().put("text", "Привет"))
        val (token, data) = pusher.sent.single()
        assertEquals("tok-b", token)
        assertEquals("message", data["type"])
        assertEquals("Привет", data["body"])
        assertEquals(chat.toString(), data["chatId"])
        assertEquals("Anna", data["actor"])
        assertEquals(a.id.toString(), data["actorId"])

        // Секретное — без текста
        call("POST", "/v1/chats/$chat/messages", a.access, JSONObject().put("text", "AAAA").put("secret", true))
        assertEquals("", pusher.sent.last().second["body"])

        // На связи по живому каналу — пуш не нужен
        core.hub.join(b.id, Inbox())
        call("POST", "/v1/chats/$chat/messages", a.access, JSONObject().put("text", "Ещё"))
        assertEquals(2, pusher.sent.size)

        // Подписка и комментарий — тоже пуши
        call("PUT", "/v1/devices/current/push", a.access, JSONObject().put("token", "tok-a"))
        call("PUT", "/v1/users/${a.id}/follow", b.access)
        assertEquals("new_follower", pusher.sent.last().second["type"])
        val postId = post(a, "Запись")
        call("POST", "/v1/posts/$postId/comments", b.access, JSONObject().put("text", "Класс"))
        assertEquals("comment", pusher.sent.last().second["type"])
        assertEquals(postId.toString(), pusher.sent.last().second["postId"])

        // Приложение удалили — токен забывается, больше не шлём
        call("PUT", "/v1/devices/current/push", a.access, JSONObject().put("token", "dead"))
        call("POST", "/v1/posts/$postId/comments", b.access, JSONObject().put("text", "Ау"))
        val before = pusher.sent.size
        call("POST", "/v1/posts/$postId/comments", b.access, JSONObject().put("text", "Ау-ау"))
        assertEquals(before, pusher.sent.size)
        assertTrue(store.devices(a.id).all { it.pushToken.isEmpty() })
    }

    @Test
    fun fcmAssertionIsSignedJwt() {
        val kp = KeyPairGenerator.getInstance("RSA").apply { initialize(2048) }.generateKeyPair()
        val pem = "-----BEGIN PRIVATE KEY-----\n" + Base64.getMimeEncoder().encodeToString(kp.private.encoded) + "\n-----END PRIVATE KEY-----\n"
        val creds = JSONObject().put("client_email", "push@memory.iam.gserviceaccount.com").put("project_id", "memory-1")
            .put("token_uri", "https://oauth2.googleapis.com/token").put("private_key", pem).toString()
        val jwt = FcmPusher(creds, clock = { now }).assertion()
        val parts = jwt.split('.')
        assertEquals(3, parts.size)
        val dec = Base64.getUrlDecoder()
        val header = JSONObject(String(dec.decode(parts[0])))
        val claims = JSONObject(String(dec.decode(parts[1])))
        assertEquals("RS256", header.getString("alg"))
        assertEquals("push@memory.iam.gserviceaccount.com", claims.getString("iss"))
        assertEquals(FcmPusher.SCOPE, claims.getString("scope"))
        assertEquals(now / 1000 + 3600, claims.getLong("exp"))
        val ok = Signature.getInstance("SHA256withRSA").apply {
            initVerify(kp.public)
            update((parts[0] + "." + parts[1]).toByteArray())
        }.verify(dec.decode(parts[2]))
        assertTrue(ok)
        assertFalse(jwt.contains("="))
    }

    /** Чек-ин со свидетелем: отметить друга, он подтверждает или снимает отметку. */
    @Test
    fun checkInWithWitness() {
        val a = register("anna")
        val b = register("boris")
        val stranger = register("clara")
        call("PUT", "/v1/users/${a.id}/follow", b.access)
        call("PUT", "/v1/devices/current/push", b.access, JSONObject().put("token", "tok-b"))
        val run = JSONObject().put("activity", "run").put("emoji", "🏃").put("title", "Бегаю").put("amount", 10).put("unit", "км")
            // Чужого и себя отметить нельзя; «подтверждение» от клиента не принимается
            .put("with", JSONArray().put(b.id).put(stranger.id).put(a.id).put(b.id)).put("witnessed", JSONArray().put(b.id))
        now += 1000
        val created = call("POST", "/v1/posts", a.access, JSONObject().put("text", "").put("checkIn", run)).json()
        val id = created.getLong("id")
        assertEquals(listOf(b.id), created.getJSONObject("checkIn").getJSONArray("with").let { w -> (0 until w.length()).map { w.getInt(it) } })
        assertEquals(0, created.getJSONObject("checkIn").getJSONArray("witnessed").length())
        assertEquals("Boris", created.getJSONArray("withInfo").getJSONObject(0).getString("name"))
        val push = pusher.sent.last()
        assertEquals("tok-b", push.first)
        assertEquals("witness", push.second["type"])
        assertEquals(id.toString(), push.second["postId"])

        // Борис видит запрос и подтверждает; Клара — не может
        assertEquals(id, items(call("GET", "/v1/me/witness", b.access)).getJSONObject(0).getLong("id"))
        assertEquals(403, call("POST", "/v1/posts/$id/witness", stranger.access).code)
        val confirmed = call("POST", "/v1/posts/$id/witness", b.access).json()
        assertEquals(b.id, confirmed.getJSONObject("checkIn").getJSONArray("witnessed").getInt(0))
        assertEquals(0, items(call("GET", "/v1/me/witness", b.access)).length())
        // Правка текста подтверждение не стирает
        call("PATCH", "/v1/posts/$id", a.access, JSONObject().put("text", "10 км вдвоём"))
        val edited = items(call("GET", "/v1/users/${a.id}/posts", b.access)).getJSONObject(0).getJSONObject("checkIn")
        assertEquals(1, edited.getJSONArray("witnessed").length())

        // «Не со мной»: отметка снимается целиком
        assertEquals(200, call("DELETE", "/v1/posts/$id/witness", b.access).code)
        val after = items(call("GET", "/v1/users/${a.id}/posts", a.access)).getJSONObject(0).getJSONObject("checkIn")
        assertEquals(0, after.getJSONArray("with").length())
        assertEquals(0, after.getJSONArray("witnessed").length())
        assertEquals(403, call("POST", "/v1/posts/$id/witness", b.access).code)
    }

    /** Отложенная запись: до выхода её видит только автор; выходит сама по таймеру или «сейчас». */
    @Test
    fun scheduledPosts() {
        val a = register("anna")
        val b = register("boris")
        call("PUT", "/v1/users/${a.id}/follow", b.access)
        // Шаг меньше жизни токена доступа (15 минут) — иначе ответы 401
        val step = 10 * 60_000L
        val created = call("POST", "/v1/posts", a.access, JSONObject().put("text", "Завтра в 9").put("publishAt", now + step))
        assertEquals(201, created.code)
        val id = created.json().getLong("id")
        assertEquals(now + step, created.json().getLong("publishAt"))
        // Друзья пока не видят: ни в ленте, ни на странице, ни по номеру
        assertEquals(0, items(call("GET", "/v1/feed", b.access)).length())
        assertEquals(0, items(call("GET", "/v1/users/${a.id}/posts", b.access)).length())
        assertEquals(403, call("PUT", "/v1/posts/$id/like", b.access).code)
        // Автор видит в «Запланированных», а в ленте — тоже нет
        assertEquals(id, items(call("GET", "/v1/me/scheduled", a.access)).getJSONObject(0).getLong("id"))
        assertEquals(0, items(call("GET", "/v1/feed", a.access)).length())
        // Рано — ничего не выходит; пора — выходит с временем выхода
        assertTrue(core.publishDue().isEmpty())
        now += step
        assertEquals(listOf(id), core.publishDue())
        val feed = items(call("GET", "/v1/feed", b.access))
        assertEquals(id, feed.getJSONObject(0).getLong("id"))
        assertEquals(now, feed.getJSONObject(0).getLong("createdAt"))
        assertFalse(feed.getJSONObject(0).has("publishAt"))
        assertEquals(0, items(call("GET", "/v1/me/scheduled", a.access)).length())

        // «Опубликовать сейчас» и перенос
        val second = call("POST", "/v1/posts", a.access, JSONObject().put("text", "Позже").put("publishAt", now + 2 * step)).json().getLong("id")
        assertEquals(204, call("PATCH", "/v1/posts/$second", a.access, JSONObject().put("publishAt", now + 3 * step)).code)
        assertEquals(now + 3 * step, items(call("GET", "/v1/me/scheduled", a.access)).getJSONObject(0).getLong("publishAt"))
        assertEquals(204, call("PATCH", "/v1/posts/$second", a.access, JSONObject().put("publishAt", 0)).code)
        assertEquals(second, items(call("GET", "/v1/feed", b.access)).getJSONObject(0).getLong("id"))

        // Чек-ин — про «сейчас»; дальше 60 дней — нельзя
        val run = JSONObject().put("activity", "run").put("emoji", "🏃").put("title", "Бегаю")
        assertEquals(422, call("POST", "/v1/posts", a.access, JSONObject().put("text", "").put("checkIn", run).put("publishAt", now + step)).code)
        assertEquals(422, call("POST", "/v1/posts", a.access, JSONObject().put("text", "x").put("publishAt", now + 61L * 24 * 60 * 60_000)).code)
    }

    /** «Продолжение следует»: серия, номера частей, «ждать продолжения» и пуш о новой части. */
    @Test
    fun seriesParts() {
        val a = register("anna")
        val b = register("boris")
        call("PUT", "/v1/users/${a.id}/follow", b.access)
        call("PUT", "/v1/devices/current/push", b.access, JSONObject().put("token", "tok-b"))
        now += 1000
        val first = call("POST", "/v1/posts", a.access, JSONObject().put("text", "Как мы строили дом").put("series", JSONObject().put("title", "  Дом у озера  ").put("part", 7))).json()
        val id = first.getLong("id")
        val s1 = first.getJSONObject("series")
        assertEquals(id, s1.getLong("id"))
        assertEquals("Дом у озера", s1.getString("title"))
        assertEquals(1, s1.getInt("part"))
        // Своя серия — «ждать» нельзя; Борис ждёт
        assertEquals(422, call("PUT", "/v1/series/$id/follow", a.access).code)
        assertEquals(true, call("PUT", "/v1/series/$id/follow", b.access).json().getBoolean("following"))
        assertTrue(items(call("GET", "/v1/users/${a.id}/posts", b.access)).getJSONObject(0).getJSONObject("series").getBoolean("following"))

        // Следующая часть: номер считает сервер, Борису — пуш
        now += 1000
        val second = call("POST", "/v1/posts", a.access, JSONObject().put("text", "Фундамент").put("series", JSONObject().put("id", id))).json()
        assertEquals(2, second.getJSONObject("series").getInt("part"))
        assertEquals("Дом у озера", second.getJSONObject("series").getString("title"))
        val push = pusher.sent.last()
        assertEquals("tok-b", push.first)
        assertEquals("series", push.second["type"])
        assertEquals(second.getLong("id").toString(), push.second["postId"])

        // Серия целиком — по порядку; «Мои серии» — у автора
        val page = call("GET", "/v1/series/$id", b.access).json()
        assertEquals(listOf(1, 2), (0 until page.getJSONArray("items").length()).map { page.getJSONArray("items").getJSONObject(it).getJSONObject("series").getInt("part") })
        assertTrue(page.getBoolean("following"))
        assertEquals(2, items(call("GET", "/v1/me/series", a.access)).getJSONObject(0).getInt("parts"))
        // Чужую серию продолжить нельзя — получится новая у Бориса
        val foreign = call("POST", "/v1/posts", b.access, JSONObject().put("text", "Я тоже").put("series", JSONObject().put("id", id).put("title", "Мой дом"))).json()
        assertEquals(1, foreign.getJSONObject("series").getInt("part"))
        assertEquals(foreign.getLong("id"), foreign.getJSONObject("series").getLong("id"))
        // Перестал ждать — третья часть без пуша
        assertEquals(false, call("DELETE", "/v1/series/$id/follow", b.access).json().getBoolean("following"))
        val pushes = pusher.sent.size
        now += 1000
        call("POST", "/v1/posts", a.access, JSONObject().put("text", "Крыша").put("series", JSONObject().put("id", id)))
        assertEquals(pushes, pusher.sent.size)
    }

    /** «Капсула встречи»: запечатана до подтверждённого «были вместе», текст получатель видит только после. */
    @Test
    fun meetingCapsule() {
        val a = register("anna")
        val b = register("boris")
        val stranger = register("clara")
        call("PUT", "/v1/users/${a.id}/follow", b.access)
        // Незнакомому — нельзя; пустую — нельзя
        assertEquals(403, call("POST", "/v1/capsules", a.access, JSONObject().put("to", stranger.id).put("text", "Привет")).code)
        assertEquals(400, call("POST", "/v1/capsules", a.access, JSONObject().put("to", b.id).put("text", "  ")).code)
        val made = call("POST", "/v1/capsules", a.access, JSONObject().put("to", b.id).put("text", "Спасибо, что тогда приехал"))
        assertEquals(201, made.code)
        val capsule = made.json().getLong("id")
        assertEquals("Спасибо, что тогда приехал", made.json().getString("text"))
        // Получатель знает, что капсула есть, но не что внутри
        val sealed = items(call("GET", "/v1/capsules", b.access)).getJSONObject(0)
        assertEquals(a.id, sealed.getInt("from"))
        assertEquals(0L, sealed.getLong("openedAt"))
        assertFalse(sealed.has("text"))
        assertEquals(403, call("DELETE", "/v1/capsules/$capsule", b.access).code)

        // Встретились: Анна отметила Бориса в чек-ине, он подтвердил — капсула открылась
        now += 1000
        val run = JSONObject().put("activity", "run").put("emoji", "🏃").put("title", "Бегаю").put("with", JSONArray().put(b.id))
        val post = call("POST", "/v1/posts", a.access, JSONObject().put("text", "").put("checkIn", run)).json().getLong("id")
        now += 1000
        call("POST", "/v1/posts/$post/witness", b.access)
        val opened = items(call("GET", "/v1/capsules", b.access)).getJSONObject(0)
        assertEquals(now, opened.getLong("openedAt"))
        assertEquals("Спасибо, что тогда приехал", opened.getString("text"))
        // Открытую получатель может убрать у себя
        assertEquals(204, call("DELETE", "/v1/capsules/$capsule", b.access).code)
        assertEquals(0, items(call("GET", "/v1/capsules", a.access)).length())
    }

    /** «Мгновения»: одно на человека, сутки, видно подписчикам; закрытый профиль — только принятым. */
    @Test
    fun momentsLiveADay() {
        val a = register("anna")
        val b = register("boris")
        val c = register("clara")
        call("PUT", "/v1/users/${a.id}/follow", b.access)
        assertEquals(400, call("PUT", "/v1/me/moment", a.access, JSONObject().put("text", " ")).code)
        assertEquals(400, call("PUT", "/v1/me/moment", a.access, JSONObject().put("text", "x".repeat(61))).code)
        val made = call("PUT", "/v1/me/moment", a.access, JSONObject().put("text", "  Еду к морю  ").put("emoji", "🌊"))
        assertEquals(200, made.code)
        assertEquals("Еду к морю", made.json().getString("text"))
        // Борис подписан — видит; Клара — нет
        val seen = items(call("GET", "/v1/moments", b.access))
        assertEquals(1, seen.length())
        assertEquals(a.id, seen.getJSONObject(0).getInt("user"))
        assertEquals("🌊", seen.getJSONObject(0).getString("emoji"))
        assertEquals(0, items(call("GET", "/v1/moments", c.access)).length())
        // Новое заменяет прежнее
        now += 1000
        call("PUT", "/v1/me/moment", a.access, JSONObject().put("text", "Уже на месте"))
        assertEquals("Уже на месте", items(call("GET", "/v1/moments", a.access)).getJSONObject(0).getString("text"))
        // Удалили — пропало
        assertEquals(204, call("DELETE", "/v1/me/moment", a.access).code)
        assertEquals(0, items(call("GET", "/v1/moments", b.access)).length())
        // Через сутки — тоже (токен живёт 15 минут, поэтому вход заново)
        call("PUT", "/v1/me/moment", a.access, JSONObject().put("text", "Снова"))
        now += 24 * 60 * 60_000L + 1
        val fresh = call("POST", "/v1/auth/login", null, JSONObject().put("login", "boris").put("password", "secret1")).json().getString("access")
        assertEquals(0, items(call("GET", "/v1/moments", fresh)).length())
    }

    /** Статистика автора: просмотры (один человек — один), «нравится», комментарии, подписчики, лучшие записи. */
    @Test
    fun authorStats() {
        val a = register("anna")
        val b = register("boris")
        val c = register("clara")
        call("PUT", "/v1/users/${a.id}/follow", b.access)
        call("PUT", "/v1/users/${a.id}/follow", c.access)
        now += 1000
        val quiet = call("POST", "/v1/posts", a.access, JSONObject().put("text", "тихая")).json().getLong("id")
        now += 1000
        val loud = call("POST", "/v1/posts", a.access, JSONObject().put("text", "громкая")).json().getLong("id")
        // Просмотры: Борис дважды — считается один; свою Анна не накручивает
        call("POST", "/v1/views", b.access, JSONObject().put("ids", JSONArray().put(loud).put(quiet)))
        call("POST", "/v1/views", b.access, JSONObject().put("ids", JSONArray().put(loud)))
        call("POST", "/v1/views", c.access, JSONObject().put("ids", JSONArray().put(loud)))
        call("POST", "/v1/views", a.access, JSONObject().put("ids", JSONArray().put(loud)))
        call("PUT", "/v1/posts/$loud/like", b.access)
        call("POST", "/v1/posts/$loud/comments", c.access, JSONObject().put("text", "огонь"))

        val s = call("GET", "/v1/me/stats", a.access, query = mapOf("days" to "7")).json()
        assertEquals(7, s.getInt("days"))
        assertEquals(2, s.getInt("posts"))
        assertEquals(3, s.getInt("views"))
        assertEquals(1, s.getInt("likes"))
        assertEquals(1, s.getInt("comments"))
        assertEquals(2, s.getInt("followers"))
        assertEquals(2, s.getInt("newFollowers"))
        assertEquals(7, s.getJSONArray("byDay").length())
        assertEquals(24, s.getJSONArray("byHour").length())
        assertEquals(3, (0 until 7).sumOf { s.getJSONArray("byDay").getInt(it) })
        val top = s.getJSONArray("top").getJSONObject(0)
        assertEquals(loud, top.getLong("id"))
        assertEquals(2, top.getInt("views"))
        // Чужую статистику не узнать: у Бориса своих записей нет
        assertEquals(0, call("GET", "/v1/me/stats", b.access).json().getInt("views"))
    }

    /** Заметки читателей: автор скрыт, свою запись не дополняют, показывают по оценкам «полезно». */
    @Test
    fun readerNotes() {
        val a = register("anna")
        val b = register("boris")
        val raters = listOf(register("clara"), register("dima"), register("egor"))
        val post = call("POST", "/v1/posts", a.access, JSONObject().put("text", "Эверест — 8848 м")).json().getLong("id")
        fun note(t: Who, text: String, postId: Long = post) =
            call("POST", "/v1/posts/$postId/notes", t.access, JSONObject().put("text", text).put("source", "https://example.org/everest"))

        assertEquals(403, note(a, "Свою запись не дополняют").code)
        assertEquals(400, note(b, "Коротко").code)
        assertEquals(400, call("POST", "/v1/posts/$post/notes", b.access, JSONObject().put("text", "Источник не ссылка тут").put("source", "javascript:alert(1)")).code)
        val created = note(b, "С 2020 года официальная высота — 8848,86 м")
        assertEquals(201, created.code)
        val id = created.json().getLong("id")
        assertEquals(409, note(b, "Ещё одна заметка к той же записи").code)

        val seen = call("GET", "/v1/posts/$post/notes", raters[0].access).json()
        val first = seen.getJSONArray("items").getJSONObject(0)
        assertEquals(false, first.getBoolean("shown"))
        assertEquals(true, first.getBoolean("canRate"))
        assertEquals(false, first.getBoolean("mine"))
        assertTrue(!first.has("author"))
        assertEquals(true, call("GET", "/v1/posts/$post/notes", b.access).json().getJSONArray("items").getJSONObject(0).getBoolean("mine"))
        assertEquals(false, call("GET", "/v1/posts/$post/notes", a.access).json().getBoolean("canWrite"))

        // Автор записи и автор заметки не оценивают
        assertEquals(403, call("PUT", "/v1/notes/$id/rating", a.access, JSONObject().put("helpful", false)).code)
        assertEquals(403, call("PUT", "/v1/notes/$id/rating", b.access, JSONObject().put("helpful", true)).code)
        // Пока «полезно» мало — в записи заметки нет
        call("PUT", "/v1/notes/$id/rating", raters[0].access, JSONObject().put("helpful", true))
        call("PUT", "/v1/notes/$id/rating", raters[1].access, JSONObject().put("helpful", true))
        assertTrue(!call("GET", "/v1/posts/$post", raters[2].access).json().has("note"))
        val rated = call("PUT", "/v1/notes/$id/rating", raters[2].access, JSONObject().put("helpful", true)).json()
        assertEquals(3, rated.getInt("helpful"))
        assertEquals("helpful", rated.getString("rating"))
        assertTrue(rated.getBoolean("shown"))
        val shown = call("GET", "/v1/posts/$post", a.access).json().getJSONObject("note")
        assertEquals("С 2020 года официальная высота — 8848,86 м", shown.getString("text"))
        assertEquals("https://example.org/everest", shown.getString("source"))
        assertTrue(!shown.has("author"))
        // И в ленте автора
        val feed = call("GET", "/v1/users/${a.id}/posts", raters[0].access).json().getJSONArray("items")
        assertTrue((0 until feed.length()).any { feed.getJSONObject(it).has("note") })
        // Передумал: снял оценку — заметку больше не показывают
        assertEquals(200, call("DELETE", "/v1/notes/$id/rating", raters[2].access).code)
        assertTrue(!call("GET", "/v1/posts/$post", a.access).json().has("note"))

        // Не больше 5 заметок в сутки
        repeat(4) { i ->
            val other = call("POST", "/v1/posts", a.access, JSONObject().put("text", "Запись $i")).json().getLong("id")
            assertEquals(201, note(b, "Контекст к записи номер $i", other).code)
        }
        val sixth = call("POST", "/v1/posts", a.access, JSONObject().put("text", "Шестая")).json().getLong("id")
        assertEquals(429, note(b, "Шестая заметка за сутки", sixth).code)

        // Удаляет только автор заметки
        assertEquals(403, call("DELETE", "/v1/notes/$id", a.access).code)
        assertEquals(204, call("DELETE", "/v1/notes/$id", b.access).code)
        assertEquals(0, call("GET", "/v1/posts/$post/notes", raters[0].access).json().getJSONArray("items").length())
    }
}
