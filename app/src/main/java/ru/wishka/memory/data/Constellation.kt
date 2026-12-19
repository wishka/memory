package ru.wishka.memory.data

import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * «Созвездие»: ваши люди — звёзды вокруг вас. Чем больше общих моментов
 * (встречи, подтверждённые «были вместе», переписка, комментарии, отметки
 * на фото, открытые капсулы), тем звезда ярче и ближе к центру. Всё
 * считается на телефоне — никуда не отправляется.
 */
data class Star(
    val user: User,
    /** Сколько общих моментов (взвешенно): встреча весит больше комментария. */
    val score: Int,
    /** Встречи: чек-ины, где «вместе» подтверждено (в обе стороны). */
    val together: Int,
    val messages: Int,
    val comments: Int,
    val tags: Int,
    val capsules: Int,
    /** Последний общий момент (мс; 0 — не знаем). */
    val lastAt: Long,
    /** Место на небе: доли от −1 до 1 от центра (я — в центре). */
    val x: Float,
    val y: Float,
    /** Яркость 0.25…1. */
    val brightness: Float,
)

object Constellation {
    /** Веса: встреча — 5, капсула — 4, отметка на фото — 3, комментарий — 2, 10 сообщений — 1. */
    private const val TOGETHER = 5
    private const val CAPSULE = 4
    private const val TAG = 3
    private const val COMMENT = 2
    private const val MESSAGES_PER_POINT = 10

    fun build(
        meId: Int,
        friends: List<User>,
        posts: List<Post>,
        chats: List<Chat>,
        witnessed: List<WitnessedCheckIn>,
        capsules: List<Capsule>,
    ): List<Star> {
        if (friends.isEmpty()) return emptyList()
        val raw = friends.map { f ->
            var last = 0L
            fun seen(at: Long) { if (at > last) last = at }
            // Встречи: мой чек-ин, где друг подтвердил, и его — где подтвердил я
            val mine = posts.filter { it.author.id == meId && it.checkIn?.witnessed?.contains(f.id) == true }
            mine.forEach { seen(it.createdAt) }
            val theirs = witnessed.filter { it.authorId == f.id }
            theirs.forEach { seen(it.at) }
            val together = mine.size + theirs.size
            // Комментарии друга под моими записями и мои — под его
            val comments = posts.sumOf { p ->
                when (p.author.id) {
                    meId -> p.commentList.count { it.author.id == f.id }.also { if (it > 0) seen(p.createdAt) }
                    f.id -> p.commentList.count { it.author.id == meId }.also { if (it > 0) seen(p.createdAt) }
                    else -> 0
                }
            }
            // Отметки на фото: он на моих, я — на его
            val tags = posts.sumOf { p ->
                val who = when (p.author.id) { meId -> f.id; f.id -> meId; else -> return@sumOf 0 }
                p.media.count { a -> a.tags.any { it.userId == who } }.also { if (it > 0) seen(p.createdAt) }
            }
            val messages = chats.filter { it.peer.id == f.id && !it.secret }.sumOf { c ->
                c.messages.maxOfOrNull { it.sentAt }?.let(::seen)
                c.messages.size
            }
            val opened = capsules.filter { !it.sealed && it.peer(meId) == f.id }
            opened.forEach { seen(it.openedAt) }
            val score = together * TOGETHER + opened.size * CAPSULE + tags * TAG + comments * COMMENT + messages / MESSAGES_PER_POINT
            Raw(f, score, together, messages, comments, tags, opened.size, last)
        }
        val top = raw.maxOf { it.score }.coerceAtLeast(1)
        // По кругу — по порядку яркости, чтобы ближние не слипались; угол сдвинут на «цвет» человека
        return raw.sortedByDescending { it.score }.mapIndexed { i, r ->
            val share = r.score.toFloat() / top
            // Ближе к центру — ярче; без общих моментов — у края
            val radius = 0.92f - 0.62f * sqrt(share)
            val angle = (i * GOLDEN + r.user.hue * 0.6) % (2 * PI)
            Star(
                r.user, r.score, r.together, r.messages, r.comments, r.tags, r.capsules, r.last,
                x = (radius * cos(angle)).toFloat(),
                y = (radius * sin(angle)).toFloat(),
                brightness = 0.25f + 0.75f * share,
            )
        }
    }

    /** Золотой угол: звёзды расходятся по кругу ровно, без скоплений. */
    private const val GOLDEN = 2.399963229728653

    private data class Raw(
        val user: User, val score: Int, val together: Int, val messages: Int,
        val comments: Int, val tags: Int, val capsules: Int, val last: Long,
    )
}
