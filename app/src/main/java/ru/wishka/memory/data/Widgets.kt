package ru.wishka.memory.data

import org.json.JSONArray
import org.json.JSONObject
import ru.wishka.memory.i18n.t
import ru.wishka.memory.i18n.tf

/**
 * Что показывают виджеты на домашнем экране. Приложение собирает снимок
 * при каждом сохранении состояния (тексты — уже на языке интерфейса) и
 * кладёт его туда, откуда виджет прочитает без запуска приложения.
 * Три виджета:
 *  - «Свежее от друзей» — три последних записи и чек-ина друзей;
 *  - «Общая цель» — шкала цели «Вместе», где вы участвуете, и ваш вклад;
 *  - «Клад рядом» — ближайший ненайденный клад.
 * Тот же снимок (тот же JSON) — WidgetData.swift на iPhone.
 */
data class WidgetData(
    val friends: List<WidgetFriendItem> = emptyList(),
    val goal: WidgetGoal? = null,
    val cache: WidgetCache? = null,
    /** Сколько чек-инов ждут «были вместе?». */
    val witnessWaiting: Int = 0,
    val updatedAt: Long = 0,
) {
    fun toJson(): JSONObject = JSONObject()
        .put("friends", JSONArray(friends.map { JSONObject().put("emoji", it.emoji).put("name", it.name).put("line", it.line).put("at", it.at).put("postId", it.postId).put("hue", it.hue.toDouble()) }))
        .put("goal", goal?.let { JSONObject().put("emoji", it.emoji).put("title", it.title).put("progress", it.progress.toDouble()).put("total", it.total).put("mine", it.mine) } ?: JSONObject.NULL)
        .put("cache", cache?.let { JSONObject().put("title", it.title).put("hint", it.hint).put("meters", it.meters) } ?: JSONObject.NULL)
        .put("witnessWaiting", witnessWaiting)
        .put("updatedAt", updatedAt)

    companion object {
        const val FRIENDS = 3

        fun fromJson(o: JSONObject?): WidgetData {
            if (o == null) return WidgetData()
            val arr = o.optJSONArray("friends") ?: JSONArray()
            return WidgetData(
                friends = (0 until arr.length()).mapNotNull { i ->
                    arr.optJSONObject(i)?.let { WidgetFriendItem(it.optString("emoji"), it.optString("name"), it.optString("line"), it.optLong("at"), it.optLong("postId"), it.optDouble("hue", 0.5).toFloat()) }
                },
                goal = o.optJSONObject("goal")?.let { WidgetGoal(it.optString("emoji"), it.optString("title"), it.optDouble("progress").toFloat(), it.optString("total"), it.optString("mine")) },
                cache = o.optJSONObject("cache")?.let { WidgetCache(it.optString("title"), it.optString("hint"), it.optDouble("meters")) },
                witnessWaiting = o.optInt("witnessWaiting"),
                updatedAt = o.optLong("updatedAt"),
            )
        }

        /**
         * Снимок из состояния. feed — лента (свои и друзей, новые сверху);
         * friendIds — друзья; now — часы (у демо-записей времени нет —
         * берём minutesAgo).
         */
        fun build(
            meId: Int,
            feed: List<Post>,
            friendIds: Set<Int>,
            together: TogetherState,
            witnessWaiting: Int,
            now: Long,
        ): WidgetData {
            val friends = feed.asSequence()
                .filter { it.author.id != meId && it.author.id in friendIds }
                .map { it to (if (it.createdAt > 0) it.createdAt else now - it.minutesAgo * 60_000L) }
                .sortedByDescending { it.second }
                .take(FRIENDS)
                .map { (p, at) -> WidgetFriendItem(emojiOf(p), p.author.name.substringBefore(' ').ifEmpty { p.author.name }, lineOf(p), at, p.id, p.author.hue) }
                .toList()
            // Цель: где вы участвуете; ни одной — самая живая из всех
            val g = together.goals.filter { it.joined }.maxByOrNull { it.mine } ?: together.goals.maxByOrNull { it.participants }
            val goal = g?.let {
                WidgetGoal(
                    it.emoji, it.title, it.progress,
                    "${amountNumber(Math.round(it.total).toDouble())} / ${amountNumber(it.target)} ${it.unit}".trim(),
                    if (it.mine > 0) tf("Ваш вклад: %s", "${amountNumber(Math.round(it.mine * 10) / 10.0)} ${it.unit}".trim()) else t("Присоединяйтесь — шкала общая"),
                )
            }
            val c = together.caches.filter { !it.foundByMe }.minByOrNull { it.at.distanceTo(together.anchor) }
            val cache = c?.let { WidgetCache(it.title, it.hint, it.at.distanceTo(together.anchor)) }
            return WidgetData(friends, goal, cache, witnessWaiting, now)
        }

        private fun emojiOf(p: Post): String = p.checkIn?.emoji ?: when {
            p.media.any { it.kind == MediaKind.Video } -> "🎬"
            p.media.isNotEmpty() -> "📷"
            p.poll != null -> "📊"
            else -> "✦"
        }

        /** «Бегаю · 6 км», «Дюна ★★★★★», «Сегодня небо было…». */
        private fun lineOf(p: Post): String {
            val c = p.checkIn
            if (c != null) {
                val what = listOf(c.subject, c.amountTitle).filter { it.isNotBlank() }.joinToString(" · ")
                return if (what.isEmpty()) c.displayTitle else "${c.displayTitle} · $what"
            }
            val text = p.text.trim().replace(Regex("\\s+"), " ")
            return when {
                text.isNotEmpty() -> text.take(80)
                p.media.isNotEmpty() -> t("Новое фото")
                else -> t("Новая запись")
            }
        }
    }
}

/** Запись друга в виджете: значок, имя, что делает, когда, куда ведёт нажатие. */
data class WidgetFriendItem(val emoji: String, val name: String, val line: String, val at: Long, val postId: Long, val hue: Float = 0.5f)

/** Общая цель: «🏃 Пробежим 1 000 000 км», шкала 0…1, «412 300 / 1 000 000 км», «Ваш вклад: 42 км». */
data class WidgetGoal(val emoji: String, val title: String, val progress: Float, val total: String, val mine: String)

/** Ближайший клад и расстояние до него (от последней известной точки). */
data class WidgetCache(val title: String, val hint: String, val meters: Double)
