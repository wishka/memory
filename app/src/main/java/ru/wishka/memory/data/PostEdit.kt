package ru.wishka.memory.data

/**
 * Правка записи после публикации: какие вложения остались, в каком
 * порядке (первое — обложка) и с какими подписями. Добавить новое при
 * правке нельзя — только убрать, переставить и подписать.
 */
object PostEdit {
    /** Подпись к одному фото (столько же пропускает сервер). */
    const val MAX_CAPTION = 200

    /** Что останется: только бывшие вложения, в порядке edited, подписи — из edited (обрезанные). */
    fun kept(original: List<Attachment>, edited: List<Attachment>): List<Attachment> =
        edited.distinctBy { it.id }.mapNotNull { e ->
            original.firstOrNull { it.id == e.id }?.copy(caption = e.caption.trim().take(MAX_CAPTION))
        }

    /** Сдвинуть вложение на шаг (−1 — левее, +1 — правее). */
    fun move(list: List<Attachment>, id: String, by: Int): List<Attachment> {
        val i = list.indexOfFirst { it.id == id }
        val j = i + by
        if (i < 0 || j !in list.indices) return list
        return list.toMutableList().also { it.add(j, it.removeAt(i)) }
    }

    /** Сделать обложкой: в начало карусели. */
    fun cover(list: List<Attachment>, id: String): List<Attachment> {
        val a = list.firstOrNull { it.id == id } ?: return list
        return listOf(a) + list.filter { it.id != id }
    }

    /** Подписать: текст подписи к одному вложению. */
    fun caption(list: List<Attachment>, id: String, text: String): List<Attachment> =
        list.map { if (it.id == id) it.copy(caption = text.take(MAX_CAPTION)) else it }
}
