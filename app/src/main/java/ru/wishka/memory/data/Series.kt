package ru.wishka.memory.data

/**
 * «Продолжение следует»: запись — часть серии («Дом у озера», часть 2).
 * id — номер первой части; part — номер этой. following — читатель ждёт
 * продолжения (о новой части скажет колокольчик и пуш).
 */
data class SeriesRef(
    val id: Long,
    val title: String,
    val part: Int,
    val following: Boolean = false,
)

object Series {
    /** Длина названия (столько же пропускает сервер). */
    const val MAX_TITLE = 60

    /** Мои серии — по последней части, свежие сверху: «Продолжить «Дом у озера» — часть 3». */
    fun mine(posts: List<Post>, meId: Int): List<SeriesRef> =
        posts.filter { it.author.id == meId }.mapNotNull { it.series }
            .groupBy { it.id }
            .map { (_, parts) -> parts.maxBy { it.part } }
            .sortedByDescending { it.id }

    /** Следующая часть своей серии; не моя или нет такой — null. */
    fun next(posts: List<Post>, meId: Int, id: Long): SeriesRef? =
        mine(posts, meId).firstOrNull { it.id == id }?.let { it.copy(part = it.part + 1, following = false) }

    /** Новая серия: первая часть, номер — номер записи. Пустое название — без серии. */
    fun start(postId: Long, title: String): SeriesRef? =
        title.trim().take(MAX_TITLE).takeIf { it.isNotEmpty() }?.let { SeriesRef(postId, it, 1) }

    /** Части серии по порядку (что есть на телефоне). */
    fun parts(posts: List<Post>, id: Long): List<Post> =
        posts.filter { it.series?.id == id }.distinctBy { it.id }.sortedBy { it.series?.part ?: 0 }

    /**
     * Новые части серий, которых я жду: known — до какой части уже сказали.
     * Ответ — записи (по порядку) и новое known.
     */
    fun fresh(posts: List<Post>, meId: Int, known: Map<Long, Int>): Pair<List<Post>, Map<Long, Int>> {
        val out = posts.filter { p ->
            val s = p.series
            s != null && p.author.id != meId && s.id in known && s.part > (known[s.id] ?: 0)
        }.sortedBy { it.series?.part ?: 0 }
        if (out.isEmpty()) return emptyList<Post>() to known
        val next = known.toMutableMap()
        out.forEach { p -> p.series?.let { s -> next[s.id] = maxOf(next[s.id] ?: 0, s.part) } }
        return out to next
    }
}
