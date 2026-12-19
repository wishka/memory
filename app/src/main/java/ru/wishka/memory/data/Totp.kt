package ru.wishka.memory.data

import java.nio.ByteBuffer
import java.security.MessageDigest
import java.security.SecureRandom
import javax.crypto.Mac
import javax.crypto.spec.SecretKeySpec

/**
 * Коды двухфакторного входа — TOTP (RFC 6238): 6 цифр, новые каждые 30
 * секунд, HMAC-SHA1, как в Google Authenticator и «Паролях» iPhone. Тот же
 * алгоритм — на сервере (server/Crypto.kt); здесь он нужен демо-серверу и
 * тестам. То же на iPhone — Totp в Data/Totp.swift.
 */
object Totp {
    const val STEP_MS = 30_000L
    private const val B32 = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567"
    private val rng = SecureRandom()

    fun base32(bytes: ByteArray): String {
        val out = StringBuilder()
        var buffer = 0
        var bits = 0
        for (b in bytes) {
            buffer = (buffer shl 8) or (b.toInt() and 0xff)
            bits += 8
            while (bits >= 5) {
                out.append(B32[(buffer shr (bits - 5)) and 31])
                bits -= 5
            }
        }
        if (bits > 0) out.append(B32[(buffer shl (5 - bits)) and 31])
        return out.toString()
    }

    /** null — не base32. Пробелы, дефисы и регистр не важны. */
    fun base32Decode(text: String): ByteArray? {
        val out = java.io.ByteArrayOutputStream()
        var buffer = 0
        var bits = 0
        for (ch in text.uppercase()) {
            if (ch == ' ' || ch == '-' || ch == '=') continue
            val v = B32.indexOf(ch)
            if (v < 0) return null
            buffer = (buffer shl 5) or v
            bits += 5
            if (bits >= 8) {
                out.write((buffer shr (bits - 8)) and 0xff)
                bits -= 8
            }
        }
        return out.toByteArray()
    }

    fun newSecret(): String = base32(ByteArray(20).also(rng::nextBytes))

    fun code(secret: String, atMs: Long): String = code(base32Decode(secret) ?: ByteArray(0), atMs / STEP_MS)

    fun code(key: ByteArray, step: Long): String {
        val mac = Mac.getInstance("HmacSHA1").apply { init(SecretKeySpec(if (key.isEmpty()) ByteArray(1) else key, "HmacSHA1")) }
        val h = mac.doFinal(ByteBuffer.allocate(8).putLong(step).array())
        val o = h[h.size - 1].toInt() and 0x0f
        val n = ((h[o].toInt() and 0x7f) shl 24) or ((h[o + 1].toInt() and 0xff) shl 16) or
            ((h[o + 2].toInt() and 0xff) shl 8) or (h[o + 3].toInt() and 0xff)
        return "%06d".format(n % 1_000_000)
    }

    /** Подходит ли код (текущее окно и соседние); ответ — шаг, null — нет или уже был. */
    fun check(code: String, secret: String, nowMs: Long, lastStep: Long = 0): Long? {
        val digits = code.filter { it.isDigit() }
        if (digits.length != 6) return null
        val key = base32Decode(secret) ?: return null
        val now = nowMs / STEP_MS
        return ((now - 1)..(now + 1)).firstOrNull { it > lastStep && MessageDigest.isEqual(code(key, it).toByteArray(), digits.toByteArray()) }
    }

    /** «abcd-efgh» — резервный код. */
    fun recoveryCode(): String = base32(ByteArray(5).also(rng::nextBytes)).lowercase().chunked(4).joinToString("-")

    /** Секрет для показа: группы по 4 знака — так проще переписать вручную. */
    fun grouped(secret: String): String = secret.chunked(4).joinToString(" ")
}
