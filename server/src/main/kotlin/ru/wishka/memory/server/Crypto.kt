package ru.wishka.memory.server

import java.security.MessageDigest
import java.security.SecureRandom
import java.util.Base64
import javax.crypto.Mac
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.SecretKeySpec
import javax.crypto.spec.PBEKeySpec

/** Пароли, токены, отпечатки — только стандартная криптография JDK. */
object Crypto {
    private val rng = SecureRandom()
    private const val ITERATIONS = 210_000

    fun randomToken(bytes: Int = 32): String {
        val b = ByteArray(bytes).also(rng::nextBytes)
        return Base64.getUrlEncoder().withoutPadding().encodeToString(b)
    }

    fun randomBytes(n: Int): ByteArray = ByteArray(n).also(rng::nextBytes)

    fun sha256(s: String): String =
        MessageDigest.getInstance("SHA-256").digest(s.toByteArray(Charsets.UTF_8)).joinToString("") { "%02x".format(it) }

    fun newSalt(): String = randomToken(16)

    /** PBKDF2-HMAC-SHA256: в базе — только это, сам пароль не хранится. */
    fun hashPassword(password: String, salt: String, iterations: Int = ITERATIONS): String {
        val spec = PBEKeySpec(password.toCharArray(), salt.toByteArray(Charsets.UTF_8), iterations, 256)
        val raw = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).encoded
        return "pbkdf2$" + iterations + "$" + Base64.getEncoder().encodeToString(raw)
    }

    // ── Двухфакторный вход: TOTP (RFC 6238) — как в Google Authenticator и «Паролях» iPhone ──

    private const val B32 = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567"
    /** Шаг кода — 30 секунд; код — 6 цифр, HMAC-SHA1 (так умеют все приложения-аутентификаторы). */
    const val TOTP_STEP_MS = 30_000L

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
        val clean = text.uppercase().filter { it != ' ' && it != '-' && it != '=' }
        val out = java.io.ByteArrayOutputStream()
        var buffer = 0
        var bits = 0
        for (ch in clean) {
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

    /** Новый секрет: 160 бит, base32 — его вводят или сканируют в приложении-аутентификаторе. */
    fun newTotpSecret(): String = base32(ByteArray(20).also(rng::nextBytes))

    /** Код для шага времени (номер 30-секундного окна с 1970). */
    fun totp(secret: ByteArray, step: Long): String {
        val mac = Mac.getInstance("HmacSHA1").apply { init(SecretKeySpec(secret, "HmacSHA1")) }
        val h = mac.doFinal(java.nio.ByteBuffer.allocate(8).putLong(step).array())
        val o = h[h.size - 1].toInt() and 0x0f
        val n = ((h[o].toInt() and 0x7f) shl 24) or ((h[o + 1].toInt() and 0xff) shl 16) or
            ((h[o + 2].toInt() and 0xff) shl 8) or (h[o + 3].toInt() and 0xff)
        return "%06d".format(n % 1_000_000)
    }

    /**
     * Подходит ли код: текущее окно и по одному соседнему (часы телефона
     * спешат или отстают). Ответ — шаг, которому код подошёл; null — не
     * подошёл или этот шаг уже использовали (код нельзя ввести дважды).
     */
    fun totpStep(code: String, secret: String, nowMs: Long, lastStep: Long): Long? {
        val digits = code.filter { it.isDigit() }
        if (digits.length != 6) return null
        val key = base32Decode(secret) ?: return null
        val now = nowMs / TOTP_STEP_MS
        for (step in (now - 1)..(now + 1)) {
            if (step <= lastStep) continue
            if (MessageDigest.isEqual(totp(key, step).toByteArray(), digits.toByteArray())) return step
        }
        return null
    }

    fun checkPassword(password: String, salt: String, stored: String): Boolean {
        val iterations = stored.split('$').getOrNull(1)?.toIntOrNull() ?: return false
        val candidate = hashPassword(password, salt, iterations)
        // Сравнение за постоянное время
        return MessageDigest.isEqual(candidate.toByteArray(), stored.toByteArray())
    }
}
