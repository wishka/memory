package ru.wishka.memory.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import ru.wishka.memory.MainActivity
import ru.wishka.memory.R
import ru.wishka.memory.data.WidgetData
import ru.wishka.memory.data.agoTitle
import ru.wishka.memory.data.distanceTitle
import ru.wishka.memory.i18n.t
import ru.wishka.memory.i18n.tf

/**
 * Виджеты на домашнем экране (data/Widgets.kt — что в них). Снимок
 * лежит в настройках приложения; приложение обновляет его при каждом
 * сохранении состояния, а виджеты перерисовываются сами — только когда
 * снимок правда изменился. Вышли из аккаунта — снимок стирается.
 */
object Widgets {
    private const val PREFS = "widgets"
    private const val KEY = "data"

    private val kinds = listOf(FriendsWidget::class.java, GoalWidget::class.java, CacheWidget::class.java)

    fun load(context: Context): WidgetData =
        WidgetData.fromJson(context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY, null)?.let { runCatching { JSONObject(it) }.getOrNull() })

    /** Новый снимок: сохранить и перерисовать виджеты, если что-то поменялось (кроме времени снимка). */
    fun publish(context: Context, data: WidgetData) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val old = prefs.getString(KEY, null)
        val fresh = data.toJson()
        if (old != null && runCatching { JSONObject(old).apply { remove("updatedAt") }.toString() }.getOrNull() == JSONObject(fresh.toString()).apply { remove("updatedAt") }.toString()) return
        prefs.edit().putString(KEY, fresh.toString()).apply()
        refreshAll(context)
    }

    /** Вышли из аккаунта: на домашнем экране не должно остаться чужого. */
    fun clear(context: Context) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().remove(KEY).apply()
        refreshAll(context)
    }

    private fun refreshAll(context: Context) {
        val mgr = AppWidgetManager.getInstance(context) ?: return
        val data = load(context)
        for (kind in kinds) {
            val ids = runCatching { mgr.getAppWidgetIds(ComponentName(context, kind)) }.getOrNull() ?: continue
            if (ids.isEmpty()) continue
            val views = render(context, kind, data)
            ids.forEach { mgr.updateAppWidget(it, views) }
        }
    }

    internal fun render(context: Context, kind: Class<*>, data: WidgetData): RemoteViews = when (kind) {
        FriendsWidget::class.java -> friends(context, data)
        GoalWidget::class.java -> goal(context, data)
        else -> cache(context, data)
    }

    /** Открыть приложение: по ссылке Memory (memory://post/123) или просто главный экран. */
    private fun open(context: Context, link: String?, code: Int): PendingIntent {
        val intent = if (link != null) Intent(Intent.ACTION_VIEW, Uri.parse(link)).setPackage(context.packageName)
        else Intent(context, MainActivity::class.java)
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        return PendingIntent.getActivity(context, code, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    private fun friends(context: Context, d: WidgetData): RemoteViews {
        val v = RemoteViews(context.packageName, R.layout.widget_friends)
        v.setTextViewText(R.id.widget_title, t("Свежее от друзей"))
        v.setOnClickPendingIntent(R.id.widget_root, open(context, null, 100))
        val rows = listOf(
            Triple(R.id.row1, R.id.row1_title, R.id.row1_line) to R.id.row1_emoji,
            Triple(R.id.row2, R.id.row2_title, R.id.row2_line) to R.id.row2_emoji,
            Triple(R.id.row3, R.id.row3_title, R.id.row3_line) to R.id.row3_emoji,
        )
        val now = System.currentTimeMillis()
        rows.forEachIndexed { i, (ids, emoji) ->
            val item = d.friends.getOrNull(i)
            if (item == null) {
                v.setViewVisibility(ids.first, View.GONE)
            } else {
                v.setViewVisibility(ids.first, View.VISIBLE)
                v.setTextViewText(emoji, item.emoji)
                v.setTextViewText(ids.second, "${item.name} · ${agoTitle(((now - item.at) / 60_000).toInt().coerceAtLeast(0))}")
                v.setTextViewText(ids.third, item.line)
                v.setOnClickPendingIntent(ids.first, open(context, "memory://post/${item.postId}", 101 + i))
            }
        }
        v.setViewVisibility(R.id.widget_empty, if (d.friends.isEmpty()) View.VISIBLE else View.GONE)
        v.setTextViewText(R.id.widget_empty, t("Пока тихо — друзья ещё ничего не выложили"))
        // «Были вместе?» — напоминание внизу
        v.setViewVisibility(R.id.widget_witness, if (d.witnessWaiting > 0) View.VISIBLE else View.GONE)
        v.setTextViewText(R.id.widget_witness, "🤝 " + tf("Ждут подтверждения: %s", d.witnessWaiting))
        return v
    }

    private fun goal(context: Context, d: WidgetData): RemoteViews {
        val v = RemoteViews(context.packageName, R.layout.widget_goal)
        v.setOnClickPendingIntent(R.id.widget_root, open(context, null, 200))
        val g = d.goal
        if (g == null) {
            v.setTextViewText(R.id.goal_title, t("Общие цели — во вкладке «Вместе»"))
            v.setTextViewText(R.id.goal_emoji, "🎯")
            v.setViewVisibility(R.id.goal_progress, View.GONE)
            v.setTextViewText(R.id.goal_total, "")
            v.setTextViewText(R.id.goal_mine, "")
            return v
        }
        v.setTextViewText(R.id.goal_emoji, g.emoji)
        v.setTextViewText(R.id.goal_title, g.title)
        v.setViewVisibility(R.id.goal_progress, View.VISIBLE)
        v.setProgressBar(R.id.goal_progress, 1000, (g.progress * 1000).toInt().coerceIn(0, 1000), false)
        v.setTextViewText(R.id.goal_total, g.total)
        v.setTextViewText(R.id.goal_mine, g.mine)
        return v
    }

    private fun cache(context: Context, d: WidgetData): RemoteViews {
        val v = RemoteViews(context.packageName, R.layout.widget_cache)
        v.setOnClickPendingIntent(R.id.widget_root, open(context, null, 300))
        v.setTextViewText(R.id.widget_title, "💎 " + t("Клад рядом"))
        val c = d.cache
        if (c == null) {
            v.setTextViewText(R.id.cache_title, t("Рядом кладов нет — спрячьте свой"))
            v.setTextViewText(R.id.cache_distance, "")
            v.setTextViewText(R.id.cache_hint, "")
            return v
        }
        v.setTextViewText(R.id.cache_title, c.title)
        v.setTextViewText(R.id.cache_distance, distanceTitle(c.meters))
        v.setTextViewText(R.id.cache_hint, c.hint)
        return v
    }
}

/** Общее у трёх виджетов: нарисовать из сохранённого снимка. */
abstract class MemoryWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val views = Widgets.render(context, javaClass, Widgets.load(context))
        ids.forEach { manager.updateAppWidget(it, views) }
    }
}

/** «Свежее от друзей»: три последних записи и чек-ина. */
class FriendsWidget : MemoryWidget()

/** «Общая цель»: шкала «Вместе» и ваш вклад. */
class GoalWidget : MemoryWidget()

/** «Клад рядом»: ближайший ненайденный клад. */
class CacheWidget : MemoryWidget()
