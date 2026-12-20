package ru.wishka.memory.data

import ru.wishka.memory.i18n.t
import ru.wishka.memory.i18n.tf
import kotlin.math.exp

/**
 * Какую ленту смотреть: «Друзья» — по времени, новые сверху; «Для вас» —
 * друзья и интересное с сервера, ближние и обсуждаемые выше; свои ленты —
 * по правилам (люди, типы записей, теги). У каждой записи — «Почему я
 * это вижу». Всё считается на телефоне.
 */
sealed class FeedChoice(val key: String) {
    data object Friends : FeedChoice("friends")
    data object ForYou : FeedChoice("foryou")
    data class Custom(val id: Long) : FeedChoice("custom:$id")

    companion object {
        fun of(key: String): FeedChoice = when {
            key == ForYou.key -> ForYou
            key.startsWith("custom:") -> key.removePrefix("custom:").toLongOrNull()?.let { Custom(it) } ?: Friends
            else -> Friends
        }
    }
}

/** Тип записи для правил своей ленты. */
enum class PostFilter(val id: String, val title: String) {
    Photos("photos", "Фото и видео"),
    CheckIns("checkins", "Чек-ины"),
    Polls("polls", "Опросы"),
    SeriesParts("series", "Серии"),
    TextOnly("text", "Только текст"),
    ;

    fun matches(p: Post): Boolean = when (this) {
        Photos -> p.media.any { it.kind != MediaKind.Document }
        CheckIns -> p.checkIn != null
        Polls -> p.poll != null
        SeriesParts -> p.series != null
        TextOnly -> p.media.isEmpty() && p.checkIn == null && p.poll == null && p.text.isNotBlank()
    }

    companion object {
        fun of(id: String) = entries.firstOrNull { it.id == id }
    }
}

/**
 * Своя лента: правила — кто (пусто — все), какие записи (пусто — любые)
 * и теги (пусто — любые). Запись подходит, если подходит под каждое
 * заданное правило.
 */
data class CustomFeed(
    val id: Long,
    val name: String,
    val people: Set<Int> = emptySet(),
    val kinds: Set<PostFilter> = emptySet(),
    val tags: Set<String> = emptySet(),
) {
    fun matches(p: Post): Boolean =
        (people.isEmpty() || p.author.id in people) &&
            (kinds.isEmpty() || kinds.any { it.matches(p) }) &&
            (tags.isEmpty() || tags.any { FeedRank.hasTag(p, it) })
}

object FeedRank {
    const val MAX_FEEDS = 8
    const val MAX_NAME = 30

    /** Сколько минут назад (у демо-записей времени нет — берём minutesAgo). */
    fun ageMinutes(p: Post, now: Long): Long =
        if (p.createdAt > 0) ((now - p.createdAt) / 60_000).coerceAtLeast(0) else p.minutesAgo.toLong()

    /** «#горы» в тексте — без регистра, тег без «#». */
    fun hasTag(p: Post, tag: String): Boolean {
        val clean = tag.trim().removePrefix("#").lowercase()
        if (clean.isEmpty()) return false
        return Regex("#([\\p{L}\\p{N}_]+)").findAll(p.text.lowercase()).any { it.groupValues[1] == clean }
    }

    /** Теги из строки «горы, #море кофе» → {горы, море, кофе}. */
    fun parseTags(text: String): Set<String> =
        text.split(',', ' ', '\n').map { it.trim().removePrefix("#").lowercase() }.filter { it.isNotEmpty() }.take(10).toSet()

    /**
     * Вес записи в «Для вас»: свежесть (полураспад ~сутки), отклик
     * (сердечки, комментарии) и близость автора (из «Созвездия»).
     */
    fun score(p: Post, now: Long, closeness: Map<Int, Float>, friend: Boolean): Double {
        val fresh = exp(-ageMinutes(p, now) / (60.0 * 24))
        val buzz = 1 + 0.08 * p.likes + 0.2 * p.comments
        val close = 1 + 1.5 * (closeness[p.author.id] ?: 0f)
        val circle = if (friend) 1.6 else 1.0
        return fresh * buzz * close * circle
    }

    /** «Для вас»: лента друзей и интересное вместе, по весу; свои записи — как есть, по весу тоже. */
    fun forYou(feed: List<Post>, explore: List<Post>, following: Set<Int>, closeness: Map<Int, Float>, now: Long): List<Post> =
        (feed + explore).distinctBy { it.id }
            .sortedByDescending { score(it, now, closeness, it.author.id in following) }

    /** Своя лента: что подходит, новые сверху. */
    fun custom(feed: List<Post>, explore: List<Post>, f: CustomFeed): List<Post> =
        (feed + explore).distinctBy { it.id }.filter(f::matches)

    /** Близость из «Созвездия»: яркость звезды 0…1 (только у друзей с общими моментами). */
    fun closeness(stars: List<Star>): Map<Int, Float> =
        stars.filter { it.score > 0 }.associate { it.user.id to it.brightness }

    /**
     * «Почему я это вижу»: короткие причины, по-русски (переводятся t()).
     * closeness — из «Созвездия», feedMark — отметка «Ленты с концом».
     */
    fun why(
        p: Post,
        choice: FeedChoice,
        meId: Int,
        following: Set<Int>,
        closeness: Map<Int, Float>,
        custom: CustomFeed?,
        feedMark: Long,
        now: Long,
    ): List<String> {
        val name = p.author.name
        if (p.author.id == meId) return listOf(t("Это ваша запись"))
        val friend = p.author.id in following
        val out = mutableListOf<String>()
        when (choice) {
            FeedChoice.Friends -> {
                out += tf("Вы подписаны на %s", name)
                out += t("Лента «Друзья» — по времени, новые сверху")
                if (feedMark > 0 && p.createdAt > feedMark) out += t("Новое с прошлого раза")
            }
            FeedChoice.ForYou -> {
                out += if (friend) tf("Вы подписаны на %s", name) else t("Популярно у других людей на сервере")
                val c = closeness[p.author.id] ?: 0f
                if (c >= 0.6f) out += tf("%s — среди самых близких в вашем «Созвездии»", name)
                else if (c > 0f) out += tf("У вас с %s есть общие моменты", name)
                if (p.likes >= 5) out += tf("Многим понравилось: %s", p.likes)
                if (p.comments >= 3) out += tf("Обсуждают: комментариев %s", p.comments)
                if (ageMinutes(p, now) < 24 * 60) out += t("Свежая запись")
            }
            is FeedChoice.Custom -> if (custom != null) {
                out += tf("Подходит под ленту «%s»", custom.name)
                if (p.author.id in custom.people) out += tf("%s — в списке людей этой ленты", name)
                custom.kinds.filter { it.matches(p) }.forEach { out += tf("Тип записи: %s", t(it.title)) }
                custom.tags.filter { hasTag(p, it) }.forEach { out += tf("Есть тег #%s", it) }
            }
        }
        return out
    }
}
