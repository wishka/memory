package ru.wishka.memory.server

/**
 * Веб-версия Memory (server/web): страница «/» и её файлы «/web/…» — из
 * ресурсов сервера (Gradle кладёт папку web в jar). Всё остальное страница
 * делает обычным API, тем же, что телефоны; токены держит только в
 * хранилище браузера своего адреса.
 *
 * Строгая политика содержимого: скрипты и стили только свои, без встроенных;
 * картинки — свои и blob: (фото записей качаются с токеном и показываются
 * копией); соединения — только к этому же серверу.
 */
object WebApp {
    /** Имена файлов — только простые: никаких «..» и подпапок. */
    private val NAME = Regex("^[a-z0-9][a-z0-9-]{0,40}\\.(js|css|svg|webmanifest|png)$")

    private val TYPES = mapOf(
        "html" to "text/html; charset=utf-8",
        "js" to "text/javascript; charset=utf-8",
        "css" to "text/css; charset=utf-8",
        "svg" to "image/svg+xml",
        "webmanifest" to "application/manifest+json",
        "png" to "image/png",
    )

    const val CSP = "default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' blob: data:; " +
        "media-src 'self' blob:; connect-src 'self' ws: wss:; font-src 'self'; object-src 'none'; " +
        "base-uri 'none'; form-action 'self'; frame-ancestors 'none'; manifest-src 'self'"

    private val HEADERS = mapOf(
        "Content-Security-Policy" to CSP,
        "X-Content-Type-Options" to "nosniff",
        "X-Frame-Options" to "DENY",
        "Referrer-Policy" to "no-referrer",
        "Permissions-Policy" to "camera=(), microphone=(), geolocation=()",
    )

    private val cache = java.util.concurrent.ConcurrentHashMap<String, ByteArray>()

    private fun resource(name: String): ByteArray? =
        cache[name] ?: WebApp::class.java.getResourceAsStream("/web/$name")?.use { it.readBytes() }?.also { cache[name] = it }

    /** «/» или «/web/<файл>»; не наше — null (дальше разбирает API). */
    fun serve(method: String, path: String): Resp? {
        if (method != "GET" && method != "HEAD") return null
        val name = when {
            path == "/" || path == "/web" -> "index.html"
            path.startsWith("/web/") -> path.removePrefix("/web/").takeIf { NAME.matches(it) } ?: return Resp(404)
            else -> return null
        }
        val bytes = resource(name) ?: return if (name == "index.html") null else Resp(404)
        val ext = name.substringAfterLast('.')
        // Страница — всегда свежая; файлы — ненадолго (у адресов есть ?v=…)
        val cacheControl = if (ext == "html") "no-cache" else "public, max-age=300"
        return Resp(200, HEADERS + ("Cache-Control" to cacheControl), if (method == "HEAD") ByteArray(0) else bytes, contentType = TYPES[ext])
    }
}
