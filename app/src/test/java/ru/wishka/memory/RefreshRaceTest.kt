package ru.wishka.memory

import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.runBlocking
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import ru.wishka.memory.data.Demo
import ru.wishka.memory.data.net.Api
import ru.wishka.memory.data.net.HttpRequest
import ru.wishka.memory.data.net.HttpResponse
import ru.wishka.memory.data.net.Session
import ru.wishka.memory.data.net.Transport

/**
 * Токен обновления одноразовый. Два запроса, получившие 401 одновременно,
 * не должны обновлять его дважды: второй получил бы 401, сессия стёрлась бы,
 * и человека выкинуло бы из аккаунта.
 */
class RefreshRaceTest {
    /** Сервер: доступ — только с актуальным токеном; токен обновления — один раз. */
    private class OneShotServer : Transport {
        var access = "a2"
        var refresh = "r1"
        var refreshCalls = 0
        /** Оба запроса успели получить 401 — только тогда отвечать на обновление. */
        val bothRejected = CompletableDeferred<Unit>()
        private var rejected = 0

        override suspend fun send(request: HttpRequest): HttpResponse {
            if (request.path == "/v1/auth/refresh") {
                refreshCalls++
                // Как настоящий сервер: токен сгорает сразу, ответ приходит потом
                val token = JSONObject(String(request.body ?: ByteArray(0))).optString("refresh")
                val valid = token == refresh
                if (valid) refresh = "r2"
                bothRejected.await()
                if (!valid) return HttpResponse(401)
                return HttpResponse(200, body = JSONObject().put("access", access).put("refresh", refresh).put("deviceId", "d").toString().toByteArray())
            }
            if (request.headers["Authorization"] != "Bearer $access") {
                if (++rejected == 2) bothRejected.complete(Unit)
                return HttpResponse(401)
            }
            return HttpResponse(200, body = "{}".toByteArray())
        }
    }

    @Test
    fun parallelExpiredRequestsRefreshOnce() = runBlocking {
        val server = OneShotServer()
        val session = Session(null, "anna").apply { save(JSONObject().put("access", "a1").put("refresh", "r1")) }
        val api = Api(server, { Demo.me }, session)

        val codes = listOf(
            async { api.call(HttpRequest("GET", "/v1/feed")).code },
            async { api.call(HttpRequest("GET", "/v1/chats")).code },
        ).awaitAll()

        assertEquals(listOf(200, 200), codes)
        assertEquals(1, server.refreshCalls)
        assertTrue("сессия не должна стираться", session.signedIn)
        assertEquals("r2", session.refresh)
    }
}
