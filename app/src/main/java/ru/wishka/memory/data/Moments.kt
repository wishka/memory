package ru.wishka.memory.data

/**
 * «Мгновения»: короткая мысль на сутки — «Еду к морю 🌊». Видна над чатами
 * у тех, кто на вас подписан. Одна на человека: новая заменяет прежнюю.
 * Ответ на мгновение уходит в личную переписку, с цитатой.
 */
data class Moment(
    val userId: Int,
    val text: String,
    val emoji: String = "",
    val createdAt: Long,
)

object Moments {
    const val TTL_MS = 24 * 60 * 60_000L
    const val MAX_TEXT = 60
    const val MAX_EMOJI = 8

    /** Живые: моложе суток, свежие первыми, по одному на человека. */
    fun active(list: List<Moment>, now: Long): List<Moment> =
        list.filter { now - it.createdAt < TTL_MS }.sortedByDescending { it.createdAt }.distinctBy { it.userId }

    /** Мгновение как строка: «🌊 Еду к морю». */
    fun title(m: Moment): String = listOf(m.emoji, m.text).filter { it.isNotBlank() }.joinToString(" ")

    /** Ответ в переписку: цитата мгновения и сам ответ. */
    fun reply(m: Moment, text: String): String = "↩ «${title(m)}»\n${text.trim()}"

    /** Демо: что «думают» друзья без сервера. */
    fun demo(now: Long): List<Moment> = listOf(
        Moment(2, "Снимаю звёзды до утра", "🔭", now - 40 * 60_000L),
        Moment(4, "Кто на выставку в субботу?", "🎨", now - 3 * 60 * 60_000L),
        Moment(6, "Плёнка проявлена!", "🎞️", now - 9 * 60 * 60_000L),
    )
}
