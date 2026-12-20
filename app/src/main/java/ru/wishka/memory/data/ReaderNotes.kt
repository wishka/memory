package ru.wishka.memory.data

import org.json.JSONObject
import ru.wishka.memory.data.net.NetError
import ru.wishka.memory.i18n.t
import ru.wishka.memory.i18n.tf

/**
 * «Заметки читателей»: контекст или поправка к чужой записи. Автор заметки
 * скрыт; показывают её под записью, когда достаточно людей отметили
 * «Полезно» (сервер: не меньше 3 и вдвое больше, чем «Бесполезно»).
 * Автор записи и автор заметки не оценивают.
 */
data class ReaderNote(val id: Long, val text: String, val source: String = "")

/** Заметка в списке «Заметки читателей» — с оценками. */
data class NoteItem(
    val id: Long,
    val text: String,
    val source: String,
    val createdAt: Long,
    val helpful: Int,
    val unhelpful: Int,
    val shown: Boolean,
    val mine: Boolean,
    val canRate: Boolean,
    /** Моя оценка: true — полезно, false — нет, null — не оценивал. */
    val rating: Boolean?,
)

/** Открытый список заметок к записи. */
data class NotesSheet(
    val postId: Long,
    val items: List<NoteItem> = emptyList(),
    val canWrite: Boolean = false,
    val loading: Boolean = true,
    val error: String? = null,
)

object ReaderNotes {
    const val MIN = 10
    const val MAX = 500
    const val SHOW_MIN = 3

    fun parse(o: JSONObject) = NoteItem(
        o.optLong("id"), o.optString("text"), o.optString("source"), o.optLong("createdAt"),
        o.optInt("helpful"), o.optInt("unhelpful"), o.optBoolean("shown"), o.optBoolean("mine"), o.optBoolean("canRate"),
        when (o.optString("rating")) { "helpful" -> true; "unhelpful" -> false; else -> null },
    )

    /** Что не так с заметкой; null — можно отправлять. */
    fun problem(text: String, source: String): String? {
        val tx = text.trim()
        val src = source.trim()
        return when {
            tx.length < MIN -> tf("Хотя бы %s знаков", MIN)
            tx.length > MAX -> tf("Не длиннее %s знаков", MAX)
            src.isNotEmpty() && !Regex("^https?://\\S+$").matches(src) -> t("Источник — ссылка, начинается с https://")
            else -> null
        }
    }

    /** Сайт источника для подписи: «example.org». */
    fun host(source: String): String =
        source.substringAfter("://", "").substringBefore('/').substringBefore('?').removePrefix("www.")

    /** Показанные — сверху, затем по перевесу «полезно». */
    fun sorted(items: List<NoteItem>) =
        items.sortedWith(compareByDescending<NoteItem> { it.shown }.thenByDescending { it.helpful - it.unhelpful }.thenBy { it.id })

    /** Оценка до ответа сервера: сразу видно нажатие. */
    fun rated(n: NoteItem, helpful: Boolean?): NoteItem {
        var h = n.helpful - if (n.rating == true) 1 else 0
        var u = n.unhelpful - if (n.rating == false) 1 else 0
        if (helpful == true) h++
        if (helpful == false) u++
        return n.copy(helpful = h, unhelpful = u, rating = helpful, shown = h >= SHOW_MIN && h >= 2 * u)
    }

    /** Ошибка сервера словами: его «error», иначе — общая. */
    fun errorText(e: Throwable): String {
        if (e is NetError && (e.kind == NetError.Kind.Offline || e.kind == NetError.Kind.Timeout)) return t("Нет связи")
        val server = runCatching { JSONObject(e.message.orEmpty()).optString("error") }.getOrNull()
        return server?.takeIf { it.isNotBlank() } ?: t("Не получилось")
    }
}
