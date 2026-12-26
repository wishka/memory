package ru.wishka.memory.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import ru.wishka.memory.data.CheckIn
import ru.wishka.memory.data.Demo
import ru.wishka.memory.data.MAX_WITH
import ru.wishka.memory.data.Nudges
import ru.wishka.memory.data.Post
import ru.wishka.memory.data.User
import ru.wishka.memory.data.waitsFor
import ru.wishka.memory.i18n.t
import ru.wishka.memory.i18n.tf
import ru.wishka.memory.ui.theme.Palette

/*
 * Чек-ин со свидетелем: автор отмечает друзей «вместе с», каждый из них
 * одним нажатием подтверждает «да, были вместе» — и чек-ин засчитывается
 * ему тоже. Тот же экран — в WitnessViews.swift на iPhone.
 */

/**
 * «Вместе с»: друзья кружками под чек-ином в новой записи. Нажатие —
 * отметить или снять; больше [MAX_WITH] не выбрать.
 */
@Composable
fun CompanionsPicker(friends: List<User>, selected: List<Int>, onChange: (List<Int>) -> Unit, modifier: Modifier = Modifier) {
    if (friends.isEmpty()) return
    Column(modifier) {
        Text(
            if (selected.size >= MAX_WITH) tf("Можно отметить до %s друзей", MAX_WITH) else "🤝 " + t("Вместе с"),
            style = MaterialTheme.typography.labelSmall,
            color = Palette.Lilac,
        )
        Spacer(Modifier.size(6.dp))
        Row(Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            friends.forEach { f ->
                val on = f.id in selected
                Column(
                    modifier = Modifier
                        .width(56.dp)
                        .clip(RoundedCornerShape(14.dp))
                        .clickable(role = Role.Checkbox) {
                            onChange(if (on) selected - f.id else if (selected.size < MAX_WITH) selected + f.id else selected)
                        }
                        .semantics { this.selected = on; contentDescription = f.name },
                    horizontalAlignment = Alignment.CenterHorizontally,
                ) {
                    Box(
                        Modifier
                            .clip(CircleShape)
                            .then(if (on) Modifier.border(2.dp, Palette.AccentA, CircleShape) else Modifier)
                            .padding(2.dp),
                    ) {
                        Avatar(f, size = 40.dp)
                        if (on) {
                            Box(
                                Modifier.align(Alignment.BottomEnd).size(16.dp).clip(CircleShape).background(Palette.AccentA),
                                contentAlignment = Alignment.Center,
                            ) { Glyph(LineIcon.Check, Palette.OnAccent, size = 11.dp) }
                        }
                    }
                    Text(
                        Nudges.firstName(f), style = MaterialTheme.typography.labelSmall,
                        color = if (on) Palette.Ink else Palette.Mist, maxLines = 1, overflow = TextOverflow.Ellipsis,
                    )
                }
            }
        }
    }
}

/**
 * Под чек-ином в карточке: «🤝 Вместе с Борисом ✓, Аней». Если отметили
 * вас и вы ещё не ответили — кнопки «Да, были вместе» и «Не со мной».
 * Автору видно, кто ещё не ответил («ждёт ответа»).
 */
@Composable
fun WithLine(post: Post, meId: Int, onAnswer: ((Boolean) -> Unit)?, modifier: Modifier = Modifier) {
    val c: CheckIn = post.checkIn ?: return
    if (c.with.isEmpty()) return
    val mine = post.author.id == meId
    Column(modifier, verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text("🤝", fontSize = 16.sp)
            Spacer(Modifier.width(6.dp))
            val names = c.with.mapNotNull { id ->
                val u = Demo.person(id) ?: return@mapNotNull null
                val name = if (id == meId) t("вы") else Nudges.firstName(u)
                when {
                    id in c.witnessed -> "$name ✓"
                    mine -> "$name (${t("ждёт ответа")})"
                    else -> name
                }
            }
            Text(
                tf("Вместе с %s", names.joinToString(", ")),
                style = MaterialTheme.typography.labelLarge,
                color = Palette.Lilac,
                maxLines = 2,
                overflow = TextOverflow.Ellipsis,
            )
        }
        if (onAnswer != null && c.waitsFor(meId)) {
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                GlowButton(t("Да, были вместе"), onClick = { onAnswer(true) })
                GhostButton(t("Не со мной"), onClick = { onAnswer(false) })
            }
        }
    }
}

/**
 * Над лентой: «Подтвердите: вы были вместе?» — чек-ины друзей, где вас
 * отметили, а записи в ленте может и не быть (старая, вне страницы).
 */
@Composable
fun WitnessRequestsCard(requests: List<Post>, meId: Int, onAnswer: (Long, Boolean) -> Unit, onOpen: (Post) -> Unit, modifier: Modifier = Modifier) {
    if (requests.isEmpty()) return
    GlassCard(modifier = modifier.fillMaxWidth()) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Text(t("Подтвердите: вы были вместе?"), style = MaterialTheme.typography.titleMedium, color = Palette.Ink)
            requests.take(3).forEach { p ->
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Row(
                        Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).clickable { onOpen(p) },
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Avatar(p.author, size = 32.dp)
                        Spacer(Modifier.width(8.dp))
                        Text(p.author.name, style = MaterialTheme.typography.labelLarge, color = Palette.Ink, maxLines = 1)
                    }
                    p.checkIn?.let { CheckInBadge(it) }
                    WithLine(p, meId, onAnswer = { yes -> onAnswer(p.id, yes) })
                }
            }
        }
    }
}
