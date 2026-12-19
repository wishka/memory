package ru.wishka.memory.data

/**
 * Черновик записи: всё, что было в поле новой записи, — текст, фото и
 * видео, чек-ин, опрос, место. Хранится только на телефоне (вместе с
 * аккаунтом), на сервер не уходит. Тот же черновик — Drafts.swift на iPhone.
 */
data class PostDraft(
    val id: Long,
    val text: String,
    val media: List<Attachment> = emptyList(),
    val checkIn: CheckIn? = null,
    val poll: PollDraft? = null,
    val place: SharedPlace? = null,
    val savedAt: Long = 0,
) {
    val isEmpty: Boolean get() = text.isBlank() && media.isEmpty() && checkIn == null && poll == null

    /** «Утром в парке…», «📷 3 фото», «🏃 Бегаю» — строка в списке черновиков. */
    val preview: String
        get() = text.trim().replace(Regex("\\s+"), " ").take(80).ifEmpty {
            checkIn?.let { "${it.emoji} ${it.displayTitle}" }
                ?: poll?.let { "📊 ${it.question}" }
                ?: if (media.isNotEmpty()) "📷 ${media.size}" else ""
        }

    companion object {
        /** Сколько черновиков держим: самые старые уходят. */
        const val LIMIT = 30
    }
}

/** Сохранить черновик: тот же id — заменить, новые — сверху, не больше LIMIT. */
fun List<PostDraft>.saved(d: PostDraft): List<PostDraft> =
    if (d.isEmpty) this else (listOf(d) + filterNot { it.id == d.id }).take(PostDraft.LIMIT)

/** Запись отложена: выйдет позже (publishAt — когда, мс). */
fun Post.scheduled(now: Long = System.currentTimeMillis()): Boolean = publishAt > now

/** Отложить можно не дальше, чем на 60 дней (столько же пропускает сервер). */
const val MAX_SCHEDULE_MS = 60L * 24 * 60 * 60_000
