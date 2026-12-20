package ru.wishka.memory.server

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.nio.file.Files

/** Веб-версия: страница и её файлы отдаются со строгими заголовками; одна запись по ссылке. */
class WebAppTest {
    private var now = 1_700_000_000_000L
    private val core = Core(MemoryStore(), Files.createTempDirectory("memory-web").toFile(), Hub(), NoPush, { it.run() }) { now }

    private fun call(method: String, path: String, token: String? = null, body: Any? = null): Resp {
        val h = HashMap<String, String>()
        if (token != null) h["Authorization"] = "Bearer $token"
        return core.handle(Req(method, path, emptyMap(), h, body?.toString()?.toByteArray()))
    }

    private fun register(login: String): Pair<Int, String> {
        val o = call("POST", "/v1/auth/register", body = JSONObject().put("login", login).put("password", "secret1")).json()
        return o.getJSONObject("user").getInt("id") to o.getString("access")
    }

    @Test
    fun pageAndFilesWithStrictHeaders() {
        val page = call("GET", "/")
        assertEquals(200, page.code)
        assertTrue(page.contentType!!.startsWith("text/html"))
        assertTrue(page.text.contains("/web/app.js"))
        assertEquals(WebApp.CSP, page.headers["Content-Security-Policy"])
        assertEquals("nosniff", page.headers["X-Content-Type-Options"])
        assertEquals("DENY", page.headers["X-Frame-Options"])
        // Встроенных скриптов нет — политика их и не пустила бы
        assertTrue(!Regex("<script(?![^>]*\\bsrc=)[^>]*>").containsMatchIn(page.text))
        for (f in listOf("app.js", "api.js", "i18n.js", "dom.js", "style.css", "icon.svg", "manifest.webmanifest")) {
            val r = call("GET", "/web/$f")
            assertEquals(f, 200, r.code)
            assertTrue(f, r.body.isNotEmpty())
        }
        assertTrue(call("GET", "/web/app.js").contentType!!.startsWith("text/javascript"))
        // Чужие пути — нет
        assertEquals(404, call("GET", "/web/../schema.sql").code)
        assertEquals(404, call("GET", "/web/logback.xml").code)
        assertEquals(404, call("GET", "/web/nope.js").code)
        // API как было: без входа — 401
        assertEquals(401, call("GET", "/v1/feed").code)
    }

    @Test
    fun onePostByLink() {
        val (_, a) = register("anna")
        val (_, b) = register("boris")
        val id = call("POST", "/v1/posts", a, JSONObject().put("text", "Ссылка на меня")).json().getLong("id")
        call("PUT", "/v1/posts/$id/like", b)
        call("POST", "/v1/posts/$id/comments", b, JSONObject().put("text", "Нашёл"))
        val o = call("GET", "/v1/posts/$id", b).json()
        assertEquals("Ссылка на меня", o.getString("text"))
        assertTrue(o.getBoolean("liked"))
        assertEquals(1, o.getInt("comments"))
        assertEquals(404, call("GET", "/v1/posts/999999999", b).code)
        // Отложенную видит только автор
        val later = call("POST", "/v1/posts", a, JSONObject().put("text", "Потом").put("publishAt", now + 3_600_000)).json().getLong("id")
        assertEquals(200, call("GET", "/v1/posts/$later", a).code)
        assertEquals(404, call("GET", "/v1/posts/$later", b).code)
    }
}
