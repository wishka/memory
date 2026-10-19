package ru.wishka.memory.server

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.nio.file.Files

/** «Личное» — переписка с самим собой: одна, со всех телефонов, без пушей, удаление и очистка. */
class PersonalChatTest {
    private var now = 1_700_000_000_000L
    private val store = MemoryStore()
    private val hub = Hub()
    private val pushes = mutableListOf<Map<String, String>>()
    private val core = Core(store, Files.createTempDirectory("self").toFile(), hub, object : Pusher {
        override fun push(token: String, data: Map<String, String>): Boolean { pushes += data; return true }
    }, { it.run() }) { now }

    private class Inbox : Hub.Peer {
        val frames = mutableListOf<JSONObject>()
        override fun send(text: String) { frames += JSONObject(text) }
    }

    private fun call(method: String, path: String, token: String? = null, body: Any? = null) =
        core.handle(Req(method, path, emptyMap(), token?.let { mapOf("Authorization" to "Bearer $it") } ?: emptyMap(), body?.toString()?.toByteArray()))

    @Test
    fun personalChatAcrossDevices() {
        val reg = call("POST", "/v1/auth/register", body = JSONObject().put("login", "anna").put("password", "secret1")).json()
        val a1 = reg.getString("access"); val me = reg.getJSONObject("user").getInt("id")
        val a2 = call("POST", "/v1/auth/login", body = JSONObject().put("login", "anna").put("password", "secret1")).json().getString("access")
        val other = call("POST", "/v1/auth/register", body = JSONObject().put("login", "boris").put("password", "secret1")).json().getString("access")
        call("PUT", "/v1/devices/current/push", a2, JSONObject().put("token", "tok"))
        val phone2 = Inbox(); hub.join(me, phone2)

        // Одна и та же переписка с обоих телефонов
        val c1 = call("POST", "/v1/chats/self", a1).json()
        assertEquals("self", c1.getString("kind"))
        assertEquals(c1.getInt("id"), call("POST", "/v1/chats/self", a2).json().getInt("id"))
        val id = c1.getInt("id")
        // Чужому — не видна
        assertEquals(403, call("GET", "/v1/chats/$id/messages", other).code)

        // Записал с первого — второй узнаёт по живому каналу; пушей нет
        val m1 = call("POST", "/v1/chats/self/messages", a1, JSONObject().put("text", "купить хлеб").put("device", "d1")).json()
        val m2 = call("POST", "/v1/chats/self/messages", a1, JSONObject().put("text", "позвонить").put("device", "d1")).json()
        assertTrue(m2.getLong("sentAt") > m1.getLong("sentAt"))
        assertEquals("купить хлеб", phone2.frames.first().getJSONObject("message").getString("text"))
        assertEquals("d1", phone2.frames.first().getJSONObject("message").getString("device"))
        assertTrue(pushes.isEmpty())
        assertEquals(2, call("GET", "/v1/chats/self/messages", a2).json().getJSONArray("items").length())
        assertEquals(1, call("GET", "/v1/chats", a2).json().getJSONArray("items").length())

        // Удалить одно — со всех телефонов; очистить — всё
        assertEquals(204, call("DELETE", "/v1/chats/self/messages/${m1.getLong("sentAt")}", a2).code)
        assertEquals("message_deleted", phone2.frames.last().getString("type"))
        assertEquals(listOf("позвонить"), call("GET", "/v1/chats/$id/messages", a1).json().getJSONArray("items").let { a -> (0 until a.length()).map { a.getJSONObject(it).getString("text") } })
        assertEquals(204, call("DELETE", "/v1/chats/self/messages", a1).code)
        assertEquals("chat_cleared", phone2.frames.last().getString("type"))
        assertEquals(0, call("GET", "/v1/chats/self/messages", a2).json().getJSONArray("items").length())
    }
}
