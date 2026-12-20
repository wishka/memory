package ru.wishka.memory.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import ru.wishka.memory.data.Attachment
import ru.wishka.memory.data.TranscriptState
import ru.wishka.memory.data.Transcripts
import ru.wishka.memory.i18n.t
import ru.wishka.memory.i18n.tf
import ru.wishka.memory.ui.theme.Palette

/** Расшифровки для пузырей и просмотра видео: что уже есть и как запустить. */
class TranscriptActions(
    val transcripts: Map<String, String>,
    val working: Map<String, TranscriptState>,
    val available: Boolean,
    val onTranscribe: (Attachment) -> Unit,
    val onRetry: (Attachment) -> Unit,
) {
    fun stateOf(a: Attachment): TranscriptState? {
        val key = Transcripts.key(a)
        return transcripts[key]?.let { TranscriptState.Done(it) } ?: working[key]
    }
}

val LocalTranscripts = compositionLocalOf<TranscriptActions?> { null }

/**
 * Под голосовым или видео: «Aa Текст» — расшифровать на телефоне; готовый
 * текст разворачивается и сворачивается. onDark — на тёмном фоне просмотра.
 */
@Composable
fun TranscriptLine(a: Attachment, modifier: Modifier = Modifier, onDark: Boolean = false) {
    val actions = LocalTranscripts.current ?: return
    if (!Transcripts.eligible(a)) return
    val st = actions.stateOf(a)
    // Нечем расшифровать и ничего нет — кнопку не показываем
    if (st == null && !actions.available) return
    var open by remember(Transcripts.key(a)) { mutableStateOf(true) }
    val ink = if (onDark) Color.White else Palette.Ink
    val mist = if (onDark) Color.White.copy(alpha = 0.7f) else Palette.Mist
    Column(modifier.widthIn(max = 300.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
        when (st) {
            null -> Chip("Aa  " + t("Текст"), mist) { actions.onTranscribe(a) }
            is TranscriptState.Working -> {
                Text(
                    if (st.progress > 0f) tf("Расшифровываем… %s%", (st.progress * 100).toInt()) else t("Расшифровываем…"),
                    style = MaterialTheme.typography.labelMedium, color = mist,
                    modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
                )
                LinearProgressIndicator(progress = { st.progress }, color = Palette.Lilac, trackColor = mist.copy(alpha = 0.2f), modifier = Modifier.widthIn(min = 120.dp, max = 200.dp))
            }
            is TranscriptState.Done -> {
                Chip(if (open) "Aa  " + t("Скрыть текст") else "Aa  " + t("Текст"), mist) { open = !open }
                if (open) {
                    Text(
                        Transcripts.shown(st.text),
                        style = MaterialTheme.typography.bodyMedium,
                        color = if (st.text.isBlank()) mist else ink,
                        modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
                    )
                }
            }
            is TranscriptState.Failed -> Row(verticalAlignment = Alignment.CenterVertically) {
                Text(st.reason, style = MaterialTheme.typography.labelMedium, color = Palette.PearlPink, modifier = Modifier.weight(1f, fill = false))
                Chip(t("Ещё раз"), mist) { actions.onRetry(a) }
            }
        }
    }
}

@Composable
private fun Chip(title: String, color: Color, onClick: () -> Unit) {
    Text(
        title,
        style = MaterialTheme.typography.labelMedium,
        color = color,
        modifier = Modifier
            .clip(RoundedCornerShape(50))
            .background(color.copy(alpha = 0.12f))
            .clickable(role = Role.Button, onClick = onClick)
            .padding(horizontal = 10.dp, vertical = 4.dp),
    )
}
