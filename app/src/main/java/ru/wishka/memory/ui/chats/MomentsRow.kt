package ru.wishka.memory.ui.chats

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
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
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import ru.wishka.memory.data.Demo
import ru.wishka.memory.data.Directory
import ru.wishka.memory.data.Moment
import ru.wishka.memory.data.Moments
import ru.wishka.memory.data.User
import ru.wishka.memory.data.agoTitle
import ru.wishka.memory.i18n.t
import ru.wishka.memory.ui.AppViewModel
import ru.wishka.memory.ui.UiState
import ru.wishka.memory.ui.components.Avatar
import ru.wishka.memory.ui.components.GlassField
import ru.wishka.memory.ui.components.glass
import ru.wishka.memory.ui.theme.Palette
import ru.wishka.memory.ui.components.MemoryAlertDialog

private fun minutesAgo(at: Long) = ((System.currentTimeMillis() - at) / 60_000).toInt().coerceAtLeast(0)

/**
 * «Мгновения» над чатами: своё (нажать — написать или сменить) и друзей
 * — облачко с мыслью над аватаром; нажать — прочитать и ответить в личку.
 */
@Composable
fun MomentsRow(vm: AppViewModel, state: UiState) {
    var editing by remember { mutableStateOf(false) }
    var open by remember { mutableStateOf<Moment?>(null) }
    LazyRow(contentPadding = PaddingValues(horizontal = 16.dp, vertical = 6.dp), horizontalArrangement = Arrangement.spacedBy(14.dp)) {
        item(key = "mine") {
            MomentBubble(state.me, state.myMomentShown?.let(Moments::title) ?: ("+ " + t("Мгновение")), mine = true) { editing = true }
        }
        items(state.momentsShown, key = { "m" + it.userId }) { m ->
            val person = person(state, m.userId) ?: return@items
            MomentBubble(person, Moments.title(m), mine = false) { open = m }
        }
    }
    if (editing) MomentEditorDialog(vm, state.myMomentShown) { editing = false }
    open?.let { m -> person(state, m.userId)?.let { p -> MomentDialog(vm, m, p) { open = null } } }
}

private fun person(state: UiState, id: Int): User? =
    state.friends.firstOrNull { it.id == id } ?: Demo.person(id) ?: Directory.get(id)

@Composable
private fun MomentBubble(user: User, text: String, mine: Boolean, onClick: () -> Unit) {
    Column(
        Modifier.widthIn(max = 96.dp).clip(RoundedCornerShape(18.dp)).clickable(onClick = onClick),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        // Облачко с мыслью — над аватаром, как записка
        Text(
            text,
            style = MaterialTheme.typography.bodyMedium.copy(fontSize = 12.sp, lineHeight = 15.sp),
            color = if (mine) Palette.Lilac else Palette.Ink,
            maxLines = 2,
            overflow = TextOverflow.Ellipsis,
            textAlign = TextAlign.Center,
            modifier = Modifier.glass(RoundedCornerShape(14.dp)).padding(horizontal = 8.dp, vertical = 5.dp),
        )
        Box(Modifier.padding(top = 4.dp)) { Avatar(user, size = 52.dp) }
        Text(
            if (mine) t("Вы") else user.name.substringBefore(' '),
            style = MaterialTheme.typography.labelSmall,
            color = Palette.Mist,
            maxLines = 1,
            modifier = Modifier.padding(top = 2.dp),
        )
    }
}

/** Своё мгновение: до 60 знаков и эмодзи; «Убрать» — стереть раньше суток. */
@Composable
private fun MomentEditorDialog(vm: AppViewModel, current: Moment?, onClose: () -> Unit) {
    var text by remember { mutableStateOf(current?.text.orEmpty()) }
    var emoji by remember { mutableStateOf(current?.emoji.orEmpty()) }
    var error by remember { mutableStateOf<String?>(null) }
    MemoryAlertDialog(
        onDismissRequest = onClose,
        containerColor = Palette.Night,
        title = { Text(t("Мгновение"), style = MaterialTheme.typography.titleMedium, color = Palette.Ink) },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text(t("Короткая мысль на сутки — её увидят друзья над чатами и смогут ответить."), style = MaterialTheme.typography.bodyMedium, color = Palette.Mist)
                GlassField(text, { text = it.take(Moments.MAX_TEXT); error = null }, t("Что у вас сейчас?"), singleLine = true)
                Text("${text.length} / ${Moments.MAX_TEXT}", style = MaterialTheme.typography.labelSmall, color = Palette.Mist)
                LazyRow(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    items(EMOJI) { e ->
                        Text(
                            e,
                            style = MaterialTheme.typography.titleLarge,
                            modifier = Modifier.size(40.dp).clip(CircleShape)
                                .glass(CircleShape, strong = e == emoji)
                                .clickable { emoji = if (e == emoji) "" else e }
                                .padding(6.dp),
                            textAlign = TextAlign.Center,
                        )
                    }
                }
                error?.let { Text(it, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.error) }
                if (current != null) {
                    Text(
                        t("Убрать мгновение"),
                        style = MaterialTheme.typography.labelLarge,
                        color = Palette.PearlPink,
                        modifier = Modifier.clip(RoundedCornerShape(50)).clickable { vm.clearMoment(); onClose() }.padding(vertical = 6.dp),
                    )
                }
            }
        },
        confirmButton = {
            TextButton(onClick = { error = vm.setMoment(text, emoji); if (error == null) onClose() }) { Text(t("Поделиться"), color = Palette.Lilac) }
        },
        dismissButton = { TextButton(onClick = onClose) { Text(t("Отмена"), color = Palette.Mist) } },
    )
}

/** Мгновение друга: что и когда; ответ — в личку с цитатой. */
@Composable
private fun MomentDialog(vm: AppViewModel, m: Moment, person: User, onClose: () -> Unit) {
    var reply by remember { mutableStateOf("") }
    var error by remember { mutableStateOf<String?>(null) }
    MemoryAlertDialog(
        onDismissRequest = onClose,
        containerColor = Palette.Night,
        title = { Text(person.name, style = MaterialTheme.typography.titleMedium, color = Palette.Ink) },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text(Moments.title(m), style = MaterialTheme.typography.headlineSmall, color = Palette.Ink)
                Text(agoTitle(minutesAgo(m.createdAt)), style = MaterialTheme.typography.labelSmall, color = Palette.Mist)
                GlassField(reply, { reply = it.take(500); error = null }, t("Ответить в личку"), singleLine = false, maxLines = 3)
                error?.let { Text(it, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.error) }
            }
        },
        confirmButton = {
            TextButton(onClick = { error = vm.replyToMoment(m, reply); if (error == null) onClose() }) { Text(t("Отправить"), color = Palette.Lilac) }
        },
        dismissButton = { TextButton(onClick = onClose) { Text(t("Закрыть"), color = Palette.Mist) } },
    )
}

/** Быстрые эмодзи для мгновения. */
private val EMOJI = listOf("✨", "☕", "🎧", "📚", "🏃", "🌊", "🎨", "🍿", "😴", "🎉", "💭", "❤️")
