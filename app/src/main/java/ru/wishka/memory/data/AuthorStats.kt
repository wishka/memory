package ru.wishka.memory.data

import org.json.JSONObject
import kotlin.math.abs

/**
 * Статистика автора за период: просмотры (один человек — один просмотр),
 * «нравится», комментарии, новые подписчики; по дням и по часам; лучшие
 * записи. С сервера — точная; без сервера — примерная, по записям на телефоне.
 */
data class AuthorStats(
    val days: Int,
    val posts: Int,
    val views: Int,
    val likes: Int,
    val comments: Int,
    val followers: Int,
    val newFollowers: Int,
    /** Просмотры по дням, от старого к новому. */
    val byDay: List<Int>,
    /** Просмотры по часам (местное время), 0…23. */
    val byHour: List<Int>,
    val top: List<TopPost>,
    /** Примерная (демо, без сервера). */
    val estimated: Boolean = false,
) {
    /** Сколько откликов на просмотр, в процентах. */
    val engagement: Int get() = if (views == 0) 0 else ((likes + comments) * 100 / views).coerceAtMost(999)
}

data class TopPost(val id: Long, val text: String, val createdAt: Long, val views: Int, val likes: Int, val comments: Int, val media: Int = 0)

object AuthorStatsMath {
    val PERIODS = listOf(7, 30, 90)

    /** Два лучших часа (местных): когда чаще всего смотрят. Пусто — данных нет. */
    fun bestHours(byHour: List<Int>): List<Int> =
        byHour.withIndex().filter { it.value > 0 }.sortedByDescending { it.value }.take(2).map { it.index }.sorted()

    /** Часы сервера (UTC) — в местные: сдвиг на offsetHours. */
    fun shiftHours(utc: List<Int>, offsetHours: Int): List<Int> =
        List(24) { h -> utc.getOrElse(((h - offsetHours) % 24 + 24) % 24) { 0 } }

    fun parse(o: JSONObject, offsetHours: Int): AuthorStats {
        fun ints(k: String) = o.optJSONArray(k)?.let { a -> (0 until a.length()).map { a.optInt(it) } }.orEmpty()
        val top = o.optJSONArray("top")?.let { a ->
            (0 until a.length()).mapNotNull { a.optJSONObject(it) }.map {
                TopPost(it.optLong("id"), it.optString("text"), it.optLong("createdAt"), it.optInt("views"), it.optInt("likes"), it.optInt("comments"), it.optInt("media"))
            }
        }.orEmpty()
        return AuthorStats(
            o.optInt("days", 7), o.optInt("posts"), o.optInt("views"), o.optInt("likes"), o.optInt("comments"),
            o.optInt("followers"), o.optInt("newFollowers"), ints("byDay"), shiftHours(ints("byHour"), offsetHours), top,
        )
    }

    /**
     * Без сервера: свои записи за период; просмотров на телефоне нет — оцениваем
     * по откликам (стабильно для одной и той же записи), отмечаем «примерно».
     */
    fun estimate(posts: List<Post>, meId: Int, followers: Int, days: Int, now: Long): AuthorStats {
        val day = 24 * 60 * 60_000L
        val since = now - days * day
        fun at(p: Post) = if (p.createdAt > 0) p.createdAt else now - p.minutesAgo * 60_000L
        val mine = posts.filter { it.author.id == meId && it.publishAt == 0L && at(it) >= since }
        fun views(p: Post) = p.likes * 6 + p.comments * 4 + 10 + (abs(p.id.hashCode()) % 25)
        val byDay = IntArray(days)
        val byHour = IntArray(24)
        val cal = java.util.Calendar.getInstance()
        mine.forEach { p ->
            val v = views(p)
            val d = ((at(p) - since) / day).toInt().coerceIn(0, days - 1)
            byDay[d] += v
            cal.timeInMillis = at(p)
            // Смотрят в первые часы после публикации — раскладываем на три часа
            val h = cal.get(java.util.Calendar.HOUR_OF_DAY)
            byHour[h] += v / 2
            byHour[(h + 1) % 24] += v / 3
            byHour[(h + 2) % 24] += v - v / 2 - v / 3
        }
        val top = mine.sortedByDescending { views(it) + 5 * it.likes + 8 * it.comments }.take(5).map {
            TopPost(it.id, it.text.take(120), at(it), views(it), it.likes, it.comments, it.media.size)
        }
        return AuthorStats(
            days, mine.size, mine.sumOf(::views), mine.sumOf { it.likes }, mine.sumOf { it.comments },
            followers, 0, byDay.toList(), byHour.toList(), top, estimated = true,
        )
    }
}
