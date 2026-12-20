package ru.wishka.memory.ui.profile

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import ru.wishka.memory.data.AuthorStats
import ru.wishka.memory.data.AuthorStatsMath
import ru.wishka.memory.data.TopPost
import ru.wishka.memory.i18n.t
import ru.wishka.memory.i18n.tf
import ru.wishka.memory.ui.AppViewModel
import ru.wishka.memory.ui.UiState
import ru.wishka.memory.ui.components.Chip
import ru.wishka.memory.ui.components.compact
import ru.wishka.memory.ui.components.GlassCard
import ru.wishka.memory.ui.theme.Palette

// ==================== СТАТИСТИКА АВТОРА ====================
fun LazyListScope.statsSection(vm: AppViewModel, state: UiState) {
    val st = state.authorStats
    item(key = "stats-periods") {
        Row(Modifier.padding(horizontal = 16.dp), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            AuthorStatsMath.PERIODS.forEach { d ->
                Chip(tf("%s дн.", d), active = state.statsDays == d) { vm.loadStats(d) }
            }
        }
    }
    if (st == null) {
        item(key = "stats-loading") {
            Text(
                if (state.statsLoading) t("Считаем…") else t("Статистики пока нет."),
                style = MaterialTheme.typography.bodyLarge, color = Palette.Mist,
                modifier = Modifier.padding(horizontal = 24.dp, vertical = 12.dp),
            )
        }
        return
    }
    if (st.estimated) item(key = "stats-estimated") {
        Text(
            t("Без сервера просмотры не считаются — цифры примерные, по откликам на записи."),
            style = MaterialTheme.typography.bodySmall, color = Palette.Mist,
            modifier = Modifier.padding(horizontal = 24.dp),
        )
    }
    item(key = "stats-totals") { Totals(st) }
    item(key = "stats-days") {
        Bars(t("ПРОСМОТРЫ ПО ДНЯМ"), st.byDay, labelAt = { i ->
            when (i) {
                st.byDay.lastIndex -> t("сегодня")
                0 -> tf("%s дн. назад", st.byDay.size - 1)
                else -> null
            }
        })
    }
    item(key = "stats-hours") {
        val best = AuthorStatsMath.bestHours(st.byHour)
        Bars(
            t("КОГДА СМОТРЯТ"), st.byHour,
            labelAt = { h -> if (h % 6 == 0 || h == 23) "$h" else null },
            footer = if (best.isEmpty()) null else tf("Лучше всего публиковать в %s", best.joinToString(t(" и ")) { "$it:00" }),
        )
    }
    item(key = "stats-top-h") {
        Text(t("ЛУЧШИЕ ЗАПИСИ"), style = MaterialTheme.typography.labelSmall, color = Palette.Mist, modifier = Modifier.padding(start = 24.dp, end = 24.dp, top = 8.dp))
    }
    if (st.top.isEmpty()) item(key = "stats-top-empty") {
        Text(t("За этот период записей не было."), style = MaterialTheme.typography.bodyMedium, color = Palette.Mist, modifier = Modifier.padding(horizontal = 24.dp))
    }
    items(st.top, key = { "top" + it.id }) { p -> TopRow(p) { vm.openPost(p.id) } }
}

@Composable
private fun Totals(st: AuthorStats) {
    GlassCard(modifier = Modifier.padding(horizontal = 16.dp).fillMaxWidth()) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Row {
                Figure(t("Просмотры"), st.views, Modifier.weight(1f))
                Figure(t("Нравится"), st.likes, Modifier.weight(1f))
                Figure(t("Комментарии"), st.comments, Modifier.weight(1f))
            }
            Row {
                Figure(t("Подписчики"), st.followers, Modifier.weight(1f), extra = if (st.newFollowers > 0) "+${st.newFollowers}" else null)
                Figure(t("Записи"), st.posts, Modifier.weight(1f))
                Figure(t("Отклик"), st.engagement, Modifier.weight(1f), suffix = "%")
            }
        }
    }
}

@Composable
private fun Figure(title: String, value: Int, modifier: Modifier, extra: String? = null, suffix: String = "") {
    Column(modifier.semantics(mergeDescendants = true) {}) {
        Row(verticalAlignment = Alignment.Bottom) {
            Text(compact(value) + suffix, style = MaterialTheme.typography.titleLarge, color = Palette.Ink)
            if (extra != null) {
                Spacer(Modifier.width(4.dp))
                Text(extra, style = MaterialTheme.typography.labelSmall, color = Palette.Lilac, modifier = Modifier.padding(bottom = 3.dp))
            }
        }
        Text(title, style = MaterialTheme.typography.labelSmall, color = Palette.Mist)
    }
}

/** Столбики без библиотек: высота — доля от наибольшего. */
@Composable
private fun Bars(title: String, values: List<Int>, labelAt: (Int) -> String?, footer: String? = null) {
    val max = (values.maxOrNull() ?: 0).coerceAtLeast(1)
    GlassCard(modifier = Modifier.padding(horizontal = 16.dp).fillMaxWidth()) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text(title, style = MaterialTheme.typography.labelSmall, color = Palette.Mist)
            Row(
                Modifier.fillMaxWidth().height(96.dp).semantics { contentDescription = title + ": " + values.joinToString(", ") },
                horizontalArrangement = Arrangement.spacedBy(if (values.size > 40) 1.dp else 3.dp),
                verticalAlignment = Alignment.Bottom,
            ) {
                values.forEach { v ->
                    Box(Modifier.weight(1f).fillMaxHeight(), contentAlignment = Alignment.BottomCenter) {
                        Box(
                            Modifier.fillMaxWidth().fillMaxHeight((v.toFloat() / max).coerceAtLeast(0.02f))
                                .clip(RoundedCornerShape(topStart = 3.dp, topEnd = 3.dp))
                                .background(if (v == max && v > 0) Palette.Lilac else Palette.Lilac.copy(alpha = 0.45f)),
                        )
                    }
                }
            }
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                values.indices.mapNotNull(labelAt).forEach { Text(it, style = MaterialTheme.typography.labelSmall, color = Palette.Mist, maxLines = 1) }
            }
            if (footer != null) Text(footer, style = MaterialTheme.typography.bodyMedium, color = Palette.Ink)
        }
    }
}

@Composable
private fun TopRow(p: TopPost, onOpen: () -> Unit) {
    GlassCard(modifier = Modifier.padding(horizontal = 16.dp).fillMaxWidth().clickable(onClick = onOpen)) {
        Column(Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Text(
                p.text.ifBlank { if (p.media > 0) t("Фото без подписи") else t("Запись") },
                style = MaterialTheme.typography.bodyMedium, color = Palette.Ink, maxLines = 2, overflow = TextOverflow.Ellipsis,
            )
            Text(
                tf("👁 %s · ♥ %s · 💬 %s", p.views, p.likes, p.comments),
                style = MaterialTheme.typography.labelSmall, color = Palette.Mist,
            )
        }
    }
}
