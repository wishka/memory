package ru.wishka.memory.data

/**
 * «Капсула встречи»: послание другу, запечатанное до следующей встречи.
 * Открывается, когда встреча подтверждена — друг подтвердил «были вместе»
 * в чек-ине (вашем или его). Пока запечатана, получатель видит только,
 * от кого она и когда оставлена; текст — после встречи. Автор свой текст
 * видит всегда. text = null — запечатана и не моя.
 */
data class Capsule(
    val id: Long,
    val fromId: Int,
    val toId: Int,
    val createdAt: Long,
    val openedAt: Long = 0,
    val text: String? = null,
    /** Создана на телефоне и ещё не дошла до сервера (номер — телефона). */
    val pending: Boolean = false,
) {
    val sealed: Boolean get() = openedAt == 0L

    /** С кем эта капсула (не я). */
    fun peer(meId: Int): Int = if (fromId == meId) toId else fromId
}

object Capsules {
    const val MAX_TEXT = 2_000
    /** Запечатанных одному человеку — не больше (как на сервере). */
    const val MAX_SEALED = 10

    /** Встреча подтверждена: открыть запечатанные между мной и другом. Ответ — новый список и сколько открылось. */
    fun open(list: List<Capsule>, meId: Int, friendId: Int, now: Long): Pair<List<Capsule>, Int> {
        var opened = 0
        val next = list.map { c ->
            if (c.sealed && c.peer(meId) == friendId && (c.fromId == meId || c.toId == meId)) { opened++; c.copy(openedAt = now) } else c
        }
        return next to opened
    }

    /** Можно ли ещё запечатать другу. */
    fun canSeal(list: List<Capsule>, meId: Int, friendId: Int): Boolean =
        list.count { it.sealed && it.fromId == meId && it.toId == friendId } < MAX_SEALED

    /** Сервер прислал список: открылись ли новые (были запечатаны у меня, теперь открыты). */
    fun newlyOpened(before: List<Capsule>, after: List<Capsule>): List<Capsule> {
        val wasSealed = before.filter { it.sealed }.map { it.id }.toSet()
        return after.filter { !it.sealed && it.id in wasSealed }
    }
}
