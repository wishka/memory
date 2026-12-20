package ru.wishka.memory.ui.groups

import androidx.compose.foundation.background
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.systemBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import ru.wishka.memory.data.Demo
import ru.wishka.memory.data.Directory
import ru.wishka.memory.data.Group
import ru.wishka.memory.data.LiveChat
import ru.wishka.memory.data.LiveRoom
import ru.wishka.memory.data.RoomMessage
import ru.wishka.memory.i18n.t
import ru.wishka.memory.i18n.tf
import ru.wishka.memory.ui.AppViewModel
import ru.wishka.memory.ui.UiState
import ru.wishka.memory.ui.components.Avatar
import ru.wishka.memory.ui.components.GlassField
import ru.wishka.memory.ui.components.Glyph
import ru.wishka.memory.ui.components.LineIcon
import ru.wishka.memory.ui.components.MemoryMenu
import ru.wishka.memory.ui.components.MenuRow
import ru.wishka.memory.ui.components.glass
import ru.wishka.memory.ui.theme.Palette
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Живой чат группы — во весь экран: общий разговор участников в реальном
 * времени. Долгое нажатие на своё (или любое в своей группе) — удалить;
 * «↩» — ответить с цитатой.
 */
@OptIn(ExperimentalFoundationApi::class)
@Composable
fun LiveRoomScreen(vm: AppViewModel, state: UiState, group: Group, room: LiveRoom) {
    var text by remember { mutableStateOf("") }
    var replyTo by remember { mutableStateOf<RoomMessage?>(null) }
    var error by remember { mutableStateOf<String?>(null) }
    val list = rememberLazyListState()
    // Новое внизу — прокрутить к нему
    LaunchedEffect(room.messages.size) { if (room.messages.isNotEmpty()) list.animateScrollToItem(room.messages.lastIndex) }
    Dialog(onDismissRequest = vm::closeRoom, properties = DialogProperties(usePlatformDefaultWidth = false)) {
        Column(Modifier.fillMaxSize().background(Palette.Void).systemBarsPadding().imePadding()) {
            Row(Modifier.fillMaxWidth().padding(12.dp), verticalAlignment = Alignment.CenterVertically) {
                Box(
                    Modifier.clip(RoundedCornerShape(50)).glass(RoundedCornerShape(50))
                        .combinedClickable(onClickLabel = t("Закрыть"), onClick = vm::closeRoom).padding(10.dp),
                ) { Glyph(LineIcon.Back, Palette.Ink, description = t("Закрыть")) }
                Spacer(Modifier.width(12.dp))
                Column(Modifier.weight(1f)) {
                    Text(group.name, style = MaterialTheme.typography.titleMedium, color = Palette.Ink, maxLines = 1)
                    Text(
                        when {
                            room.loading -> t("Подключаемся…")
                            room.error != null -> room.error
                            room.online > 0 -> tf("Живой чат · на связи: %s", room.online)
                            else -> t("Живой чат")
                        },
                        style = MaterialTheme.typography.labelSmall,
                        color = Palette.Mist,
                    )
                }
            }
            LazyColumn(
                Modifier.weight(1f).fillMaxWidth(),
                state = list,
                contentPadding = PaddingValues(horizontal = 12.dp, vertical = 8.dp),
                verticalArrangement = Arrangement.spacedBy(6.dp),
            ) {
                if (room.messages.isEmpty() && !room.loading) item {
                    Text(
                        t("Здесь пока тихо. Напишите первым — увидят все участники, кто сейчас в чате."),
                        style = MaterialTheme.typography.bodyMedium,
                        color = Palette.Mist,
                        modifier = Modifier.padding(24.dp),
                    )
                }
                items(room.messages, key = { it.id }) { m ->
                    RoomBubble(vm, state, group, room, m) { replyTo = it }
                }
            }
            replyTo?.let { r ->
                Text(
                    "↩ " + r.text.take(80) + "  ✕",
                    style = MaterialTheme.typography.labelLarge,
                    color = Palette.Lilac,
                    maxLines = 1,
                    modifier = Modifier.padding(horizontal = 16.dp, vertical = 4.dp).clip(RoundedCornerShape(50))
                        .combinedClickable(onClickLabel = t("Без ответа")) { replyTo = null },
                )
            }
            error?.let { Text(it, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.error, modifier = Modifier.padding(horizontal = 16.dp)) }
            Row(Modifier.fillMaxWidth().padding(12.dp), verticalAlignment = Alignment.CenterVertically) {
                GlassField(
                    text, { text = it.take(LiveChat.MAX_TEXT); error = null }, t("Сообщение в чат группы"),
                    singleLine = false, maxLines = 4,
                    modifier = Modifier.weight(1f).glass(RoundedCornerShape(22.dp)),
                )
                Spacer(Modifier.width(8.dp))
                Box(
                    Modifier.clip(RoundedCornerShape(50)).glass(RoundedCornerShape(50), strong = text.isNotBlank())
                        .combinedClickable(onClickLabel = t("Отправить"), enabled = text.isNotBlank()) {
                            error = vm.sayInRoom(text, replyTo?.id?.takeIf { it > 0 } ?: 0)
                            if (error == null) { text = ""; replyTo = null }
                        }
                        .padding(12.dp),
                ) { Glyph(LineIcon.Send, Palette.Lilac, description = t("Отправить")) }
            }
        }
    }
}

@OptIn(ExperimentalFoundationApi::class)
@Composable
private fun RoomBubble(vm: AppViewModel, state: UiState, group: Group, room: LiveRoom, m: RoomMessage, onReply: (RoomMessage) -> Unit) {
    val mine = m.authorId == state.me.id
    val author = if (mine) state.me else state.friends.firstOrNull { it.id == m.authorId } ?: Demo.person(m.authorId) ?: Directory.get(m.authorId)
    var menu by remember { mutableStateOf(false) }
    val quoted = room.messages.firstOrNull { it.id == m.replyTo && m.replyTo > 0 }
    Row(Modifier.fillMaxWidth(), horizontalArrangement = if (mine) Arrangement.End else Arrangement.Start, verticalAlignment = Alignment.Bottom) {
        if (!mine && author != null) {
            Avatar(author, size = 28.dp)
            Spacer(Modifier.width(6.dp))
        }
        Box {
            Column(
                Modifier.widthIn(max = 280.dp).clip(RoundedCornerShape(18.dp)).glass(RoundedCornerShape(18.dp), strong = mine)
                    .combinedClickable(onLongClick = { menu = true }, onClick = { menu = true })
                    .padding(horizontal = 12.dp, vertical = 8.dp),
            ) {
                if (!mine) Text(author?.name ?: t("Участник"), style = MaterialTheme.typography.labelSmall, color = Palette.Lilac)
                quoted?.let { Text("↩ " + it.text.take(60), style = MaterialTheme.typography.labelSmall, color = Palette.Mist, maxLines = 1) }
                Text(m.text, style = MaterialTheme.typography.bodyLarge, color = Palette.Ink)
                Text(
                    if (m.pending) "…" else SimpleDateFormat("HH:mm", Locale.getDefault()).format(Date(m.sentAt)),
                    style = MaterialTheme.typography.labelSmall,
                    color = Palette.Mist,
                    modifier = Modifier.align(Alignment.End),
                )
            }
            MemoryMenu(expanded = menu, onDismiss = { menu = false }) {
                if (!m.pending) MenuRow(LineIcon.Reply, t("Ответить")) { menu = false; onReply(m) }
                if (mine || group.mine) MenuRow(LineIcon.Trash, t("Удалить"), color = Palette.PearlPink) { menu = false; vm.deleteRoomMessage(m.id) }
            }
        }
    }
}
