package ru.wishka.memory.data

import ru.wishka.memory.i18n.t

/**
 * Расшифровка голосовых и видео в текст — на самом телефоне: звук никуда
 * не уходит, поэтому работает и в секретных переписках. Готовый текст
 * запоминается (по вложению) и показывается под пузырём.
 */
sealed class TranscriptState {
    /** Идёт расшифровка; progress 0…1 — сколько звука уже прочитано. */
    data class Working(val progress: Float = 0f) : TranscriptState()
    data class Done(val text: String) : TranscriptState()
    data class Failed(val reason: String) : TranscriptState()
}

/** Почему не вышло — словами для человека. */
class TranscriptError(val reason: String) : Exception(reason)

/** Распознавание речи из файла (на Android — SpeechToText, в тестах — подмена). */
interface SpeechEngine {
    /** Можно ли расшифровывать на этом телефоне вообще. */
    val available: Boolean

    /** Текст из звука файла; language — «ru-RU». Ошибка — TranscriptError. */
    suspend fun transcribe(path: String, language: String, onProgress: (Float) -> Unit): String
}

object Transcripts {
    /** Дольше не расшифровываем: распознавание на телефоне медленное и греет его. */
    const val MAX_MS = 10 * 60_000L

    /** Ключ вложения: id, а у старых без id — путь. */
    fun key(a: Attachment): String = a.id.ifEmpty { a.path }

    /** Что можно расшифровать: голосовое и видео (не гифка). */
    fun eligible(a: Attachment): Boolean = (a.voice || (a.kind == MediaKind.Video && !a.isGif)) && !a.sticker

    /** Слишком длинное — заранее, если длительность известна. */
    fun tooLong(a: Attachment): Boolean = a.durationMs > MAX_MS

    /**
     * Куски распознавания — в текст: без лишних пробелов, каждое предложение
     * с заглавной; пустые куски выбрасываем.
     */
    fun join(segments: List<String>): String =
        segments.map { it.trim() }.filter { it.isNotEmpty() }
            .joinToString(" ") { s -> s.replaceFirstChar { c -> c.titlecase() } }
            .replace(Regex("\\s+"), " ")

    /** Пусто — речи не нашлось. */
    fun shown(text: String): String = text.ifBlank { t("Речи не слышно") }
}

/**
 * Звук — в 16 кГц моно 16 бит: так его ждёт распознавание. Каналы
 * усредняются, частота понижается (или повышается) линейной интерполяцией;
 * куски можно подавать по одному — положение между ними запоминается.
 */
class Resampler(private val inRate: Int, private val channels: Int, private val outRate: Int = 16_000) {
    private val step = inRate.toDouble() / outRate
    /** Где мы в потоке входных отсчётов (моно) — с дробной частью. */
    private var pos = 0.0
    /** Последний отсчёт прошлого куска — для интерполяции на стыке. */
    private var last: Short = 0
    private var consumed = 0L

    fun feed(interleaved: ShortArray, count: Int = interleaved.size): ShortArray {
        val frames = count / channels.coerceAtLeast(1)
        if (frames == 0) return ShortArray(0)
        val mono = ShortArray(frames) { f ->
            var sum = 0
            for (c in 0 until channels) sum += interleaved[f * channels + c]
            (sum / channels).toShort()
        }
        val out = ArrayList<Short>((frames / step).toInt() + 2)
        // pos — относительно начала этого куска; -1 — последний отсчёт прошлого
        while (true) {
            val local = pos - consumed
            val i = kotlin.math.floor(local).toInt()
            if (i + 1 >= frames) break
            val a = if (i < 0) last.toInt() else mono[i].toInt()
            val b = mono[i + 1].toInt()
            val frac = local - i
            out.add((a + (b - a) * frac).toInt().toShort())
            pos += step
        }
        consumed += frames
        last = mono[frames - 1]
        return out.toShortArray()
    }
}
