package ru.wishka.memory.data

/**
 * Живой чат группы: общий разговор всех участников, в реальном времени.
 * id — номер сервера (у ещё не отправленного — отрицательный, pending).
 */
data class RoomMessage(
    val id: Long,
    val communityId: Int,
    val authorId: Int,
    val text: String,
    val sentAt: Long,
    val replyTo: Long = 0,
    val pending: Boolean = false,
)

/** Открытый чат группы: сообщения по порядку и сколько участников на связи. */
data class LiveRoom(
    val communityId: Int,
    val messages: List<RoomMessage> = emptyList(),
    val online: Int = 0,
    val loading: Boolean = false,
    val error: String? = null,
)

object LiveChat {
    const val MAX_TEXT = 1_000
    /** Сколько держать в памяти открытого чата. */
    const val KEEP = 300

    /** Добавить пришедшие: без повторов, по номеру; отправленное своё — заменяет ожидающее с тем же текстом. */
    fun merge(room: LiveRoom, incoming: List<RoomMessage>, meId: Int): LiveRoom {
        if (incoming.isEmpty()) return room
        var list = room.messages
        incoming.forEach { m ->
            if (list.any { it.id == m.id }) return@forEach
            val waiting = list.indexOfFirst { it.pending && it.authorId == meId && m.authorId == meId && it.text == m.text }
            list = if (waiting >= 0) list.toMutableList().also { it[waiting] = m } else list + m
        }
        val sorted = list.sortedWith(compareBy<RoomMessage> { it.pending }.thenBy { if (it.pending) it.sentAt else it.id })
        return room.copy(messages = sorted.takeLast(KEEP))
    }

    /** Последний номер с сервера — догонять «новее чем». */
    fun lastId(room: LiveRoom): Long = room.messages.filter { !it.pending }.maxOfOrNull { it.id } ?: 0

    /** Демо: что отвечают участники группы без сервера. */
    val demoReplies = listOf(
        "Отличная мысль!",
        "Я в деле 🙌",
        "А во сколько?",
        "Кто ещё с нами?",
        "Ха, согласна",
        "Давайте в субботу",
    )
}
