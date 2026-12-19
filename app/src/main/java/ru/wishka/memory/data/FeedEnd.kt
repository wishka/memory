package ru.wishka.memory.data

/**
 * «Лента с концом»: лента не бесконечная. Сверху — новое с прошлого
 * раза, потом честная отметка «Новое закончилось ✦», а то, что вы уже
 * видели, свёрнуто под кнопкой. Где остановились, помнит телефон
 * (seenAt — время самой свежей записи, до которой вы дочитали).
 */
object FeedEnd {
    /**
     * Разделить ленту: новое (свежее отметки) и уже виденное, порядок
     * сохраняется. Свои записи новыми не считаются — их вы видели.
     * mark = 0 — первый раз: отметки ещё нет, всё «новое».
     */
    fun split(posts: List<Post>, mark: Long, meId: Int): Pair<List<Post>, List<Post>> {
        if (mark <= 0) return posts to emptyList()
        return posts.partition { it.author.id != meId && it.createdAt > mark }
    }

    /** Дочитали до отметки: самая свежая запись ленты — уже виденная. */
    fun seenAt(posts: List<Post>, before: Long): Long = maxOf(before, posts.maxOfOrNull { it.createdAt } ?: 0L)
}
