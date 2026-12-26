package ru.wishka.memory.ui.feed

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.unit.dp
import ru.wishka.memory.data.NoteItem
import ru.wishka.memory.data.NotesSheet
import ru.wishka.memory.data.ReaderNote
import ru.wishka.memory.data.ReaderNotes
import ru.wishka.memory.i18n.t
import ru.wishka.memory.i18n.tf
import ru.wishka.memory.ui.AppViewModel
import ru.wishka.memory.ui.UiState
import ru.wishka.memory.ui.components.GlassField
import ru.wishka.memory.ui.components.LocalLinkActions
import ru.wishka.memory.ui.theme.Palette
import ru.wishka.memory.ui.components.MemoryAlertDialog

/** Под записью: «Читатели добавили контекст» — нажать, чтобы оценить или прочитать все. */
@Composable
fun NoteCard(note: ReaderNote, onOpen: () -> Unit) {
    val links = LocalLinkActions.current
    Column(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(14.dp))
            .border(1.dp, Palette.Lilac.copy(alpha = 0.5f), RoundedCornerShape(14.dp))
            .background(Palette.Lilac.copy(alpha = 0.08f))
            .clickable(role = Role.Button, onClickLabel = t("Заметки читателей"), onClick = onOpen)
            .padding(12.dp),
        verticalArrangement = Arrangement.spacedBy(6.dp),
    ) {
        Text("📝 " + t("Читатели добавили контекст"), style = MaterialTheme.typography.labelLarge, color = Palette.Lilac)
        Text(note.text, style = MaterialTheme.typography.bodyMedium, color = Palette.Ink)
        if (note.source.isNotEmpty()) {
            Text(
                "↗ " + ReaderNotes.host(note.source),
                style = MaterialTheme.typography.labelMedium,
                color = Palette.Lilac,
                modifier = Modifier.clip(RoundedCornerShape(6.dp)).clickable(role = Role.Button) { links?.onUrl?.invoke(note.source) },
            )
        }
    }
}

/** Все заметки к записи: оценить, написать свою, удалить свою. */
@Composable
fun NotesDialog(vm: AppViewModel, state: UiState, sheet: NotesSheet) {
    val post = state.findPost(sheet.postId)
    val mineP = post?.author?.id == state.me.id
    var writing by remember(sheet.postId) { mutableStateOf(false) }
    var text by remember(sheet.postId) { mutableStateOf("") }
    var source by remember(sheet.postId) { mutableStateOf("") }
    var error by remember(sheet.postId) { mutableStateOf<String?>(null) }
    var sending by remember(sheet.postId) { mutableStateOf(false) }
    MemoryAlertDialog(
        onDismissRequest = vm::closeNotes,
        containerColor = Palette.Night,
        title = { Text(t("Заметки читателей"), style = MaterialTheme.typography.titleMedium, color = Palette.Ink) },
        text = {
            Column(Modifier.heightIn(max = 520.dp).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text(
                    if (mineP) t("Читатели могут добавить к вашей записи контекст. Его покажут, когда достаточно людей отметят его полезным; кто написал — не видно.")
                    else t("Добавьте контекст, если в записи чего-то не хватает или есть ошибка. Заметку покажут, когда её отметят полезной хотя бы трое; ваше имя не видно."),
                    style = MaterialTheme.typography.bodySmall,
                    color = Palette.Mist,
                )
                when {
                    sheet.loading -> Text(t("Загружаем…"), style = MaterialTheme.typography.bodyMedium, color = Palette.Mist)
                    sheet.error != null -> Text(sheet.error, style = MaterialTheme.typography.bodyMedium, color = Palette.PearlPink)
                    sheet.items.isEmpty() && !writing -> Text(t("Заметок пока нет."), style = MaterialTheme.typography.bodyMedium, color = Palette.Mist)
                }
                sheet.items.forEach { n -> NoteRow(n, onRate = { vm.rateNote(n.id, it) }, onDelete = { vm.deleteNote(n.id) }) }
                if (sheet.canWrite && !sheet.loading) {
                    if (!writing) {
                        TextButton(onClick = { writing = true }) { Text("＋ " + t("Написать заметку"), color = Palette.Lilac) }
                    } else {
                        GlassField(text, { text = it.take(ReaderNotes.MAX); error = null }, t("Что важно знать о записи? Факты, без оценок"), maxLines = 8)
                        Text(tf("%s / %s", text.length, ReaderNotes.MAX), style = MaterialTheme.typography.labelSmall, color = Palette.Mist)
                        GlassField(source, { source = it.take(500); error = null }, t("Источник: https://…"), singleLine = true)
                        error?.let { Text(it, style = MaterialTheme.typography.bodyMedium, color = Palette.PearlPink) }
                    }
                }
            }
        },
        confirmButton = {
            if (writing) {
                TextButton(enabled = !sending, onClick = {
                    sending = true
                    vm.writeNote(text, source) { problem ->
                        sending = false
                        error = problem
                        if (problem == null) { writing = false; text = ""; source = "" }
                    }
                }) { Text(t("Отправить"), color = Palette.Lilac) }
            } else {
                TextButton(onClick = vm::closeNotes) { Text(t("Готово"), color = Palette.Lilac) }
            }
        },
        dismissButton = {
            if (writing) TextButton(onClick = { writing = false; error = null }) { Text(t("Отмена"), color = Palette.Mist) }
        },
    )
}

@Composable
private fun NoteRow(n: NoteItem, onRate: (Boolean) -> Unit, onDelete: () -> Unit) {
    val links = LocalLinkActions.current
    Column(
        Modifier.fillMaxWidth().clip(RoundedCornerShape(14.dp))
            .background(if (n.shown) Palette.Lilac.copy(alpha = 0.10f) else Palette.Mist.copy(alpha = 0.06f))
            .padding(12.dp),
        verticalArrangement = Arrangement.spacedBy(6.dp),
    ) {
        Text(
            when {
                n.shown -> "✓ " + t("Показывается под записью")
                n.mine -> t("Ваша заметка · ждёт оценок")
                else -> t("Ждёт оценок")
            },
            style = MaterialTheme.typography.labelSmall,
            color = if (n.shown) Palette.Lilac else Palette.Mist,
        )
        Text(n.text, style = MaterialTheme.typography.bodyMedium, color = Palette.Ink)
        if (n.source.isNotEmpty()) {
            Text(
                "↗ " + ReaderNotes.host(n.source),
                style = MaterialTheme.typography.labelMedium,
                color = Palette.Lilac,
                modifier = Modifier.clip(RoundedCornerShape(6.dp)).clickable(role = Role.Button) { links?.onUrl?.invoke(n.source) },
            )
        }
        Row(verticalAlignment = Alignment.CenterVertically) {
            if (n.canRate) {
                RateChip("👍 " + t("Полезно"), n.helpful, n.rating == true) { onRate(true) }
                Spacer(Modifier.width(8.dp))
                RateChip("👎 " + t("Бесполезно"), n.unhelpful, n.rating == false) { onRate(false) }
            } else {
                Text(tf("👍 %s · 👎 %s", n.helpful, n.unhelpful), style = MaterialTheme.typography.labelMedium, color = Palette.Mist)
            }
            Spacer(Modifier.weight(1f))
            if (n.mine) {
                Text(
                    t("Удалить"),
                    style = MaterialTheme.typography.labelMedium,
                    color = Palette.PearlPink,
                    modifier = Modifier.clip(RoundedCornerShape(50)).clickable(role = Role.Button, onClick = onDelete).padding(6.dp),
                )
            }
        }
    }
}

@Composable
private fun RateChip(title: String, count: Int, on: Boolean, onClick: () -> Unit) {
    Text(
        "$title $count",
        style = MaterialTheme.typography.labelMedium,
        color = if (on) Palette.Night else Palette.Ink,
        modifier = Modifier
            .clip(RoundedCornerShape(50))
            .background(if (on) Palette.Lilac else Palette.Mist.copy(alpha = 0.12f))
            .clickable(role = Role.Button, onClick = onClick)
            .semantics { selected = on; contentDescription = "$title: $count" }
            .padding(horizontal = 12.dp, vertical = 6.dp),
    )
}
