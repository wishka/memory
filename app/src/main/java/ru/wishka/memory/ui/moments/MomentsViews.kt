package ru.wishka.memory.ui.moments

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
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
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import ru.wishka.memory.data.Capsule
import ru.wishka.memory.data.Constellation
import ru.wishka.memory.data.Post
import ru.wishka.memory.data.Series
import ru.wishka.memory.data.SeriesRef
import ru.wishka.memory.data.Star
import ru.wishka.memory.data.User
import ru.wishka.memory.data.agoTitle
import ru.wishka.memory.i18n.t
import ru.wishka.memory.i18n.tf
import ru.wishka.memory.ui.AppViewModel
import ru.wishka.memory.ui.UiState
import ru.wishka.memory.ui.components.Avatar
import ru.wishka.memory.ui.components.GhostButton
import ru.wishka.memory.ui.components.GlassCard
import ru.wishka.memory.ui.components.GlassField
import ru.wishka.memory.ui.components.GlowButton
import ru.wishka.memory.ui.components.Glyph
import ru.wishka.memory.ui.components.LineIcon
import ru.wishka.memory.ui.components.ScreenTitle
import ru.wishka.memory.ui.components.label
import ru.wishka.memory.ui.components.glass
import ru.wishka.memory.ui.theme.Palette
import kotlin.math.hypot
import ru.wishka.memory.ui.components.MemoryAlertDialog

private fun minutesAgo(at: Long): Int = ((System.currentTimeMillis() - at) / 60_000).toInt().coerceAtLeast(0)

// ==================== «КАПСУЛЫ ВСТРЕЧИ» ====================

/**
 * Написать капсулу другу: запечатается до следующей встречи (когда
 * «были вместе» подтверждено в чек-ине).
 */
@Composable
fun CapsuleDialog(friend: User, onSeal: (String) -> String?, onDismiss: () -> Unit) {
    var text by remember { mutableStateOf("") }
    var error by remember { mutableStateOf<String?>(null) }
    MemoryAlertDialog(
        onDismissRequest = onDismiss,
        containerColor = Palette.Night,
        title = { Text(tf("Капсула для %s", friend.name), style = MaterialTheme.typography.titleMedium, color = Palette.Ink) },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text(
                    t("Напишите то, что хочется сказать при встрече. Капсула откроется у вас обоих, когда вы увидитесь и отметите это в чек-ине «вместе с»."),
                    style = MaterialTheme.typography.bodyMedium,
                    color = Palette.Mist,
                )
                GlassField(text, { text = it.take(ru.wishka.memory.data.Capsules.MAX_TEXT); error = null }, t("Что положить в капсулу"), maxLines = 8)
                error?.let { Text(it, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.error) }
            }
        },
        confirmButton = {
            TextButton(enabled = text.isNotBlank(), onClick = { error = onSeal(text); if (error == null) onDismiss() }) {
                Text(t("Запечатать"), color = Palette.Lilac)
            }
        },
        dismissButton = { TextButton(onClick = onDismiss) { Text(t("Отмена"), color = Palette.Mist) } },
    )
}

/** Раздел «Капсулы встречи»: ждут меня, открытые, мои запечатанные. */
fun LazyListScope.capsulesSection(vm: AppViewModel, state: UiState) {
    val me = state.me.id
    val waiting = state.capsules.filter { it.sealed && it.toId == me }
    val opened = state.capsules.filter { !it.sealed }
    val mine = state.capsules.filter { it.sealed && it.fromId == me }
    item(key = "capsules-about") {
        Text(
            t("Капсула — послание другу, которое откроется, когда вы встретитесь. Встреча — это чек-ин «вместе с», который друг подтвердил. Оставить капсулу можно на странице друга."),
            style = MaterialTheme.typography.bodyMedium,
            color = Palette.Mist,
            modifier = Modifier.padding(horizontal = 24.dp),
        )
    }
    if (state.capsules.isEmpty()) item(key = "capsules-empty") {
        Text(t("Капсул пока нет."), style = MaterialTheme.typography.bodyLarge, color = Palette.Mist, modifier = Modifier.padding(horizontal = 24.dp, vertical = 12.dp))
    }
    fun header(key: String, title: String, n: Int) = item(key = key) {
        Text("$title · $n", style = MaterialTheme.typography.labelSmall, color = Palette.Mist, modifier = Modifier.padding(start = 24.dp, end = 24.dp, top = 8.dp))
    }
    if (waiting.isNotEmpty()) {
        header("h-waiting", t("ЖДУТ ВСТРЕЧИ"), waiting.size)
        items(waiting, key = { "c" + it.id }) { c -> CapsuleCard(vm, state, c) }
    }
    if (opened.isNotEmpty()) {
        header("h-opened", t("ОТКРЫТЫЕ"), opened.size)
        items(opened, key = { "c" + it.id }) { c -> CapsuleCard(vm, state, c) }
    }
    if (mine.isNotEmpty()) {
        header("h-mine", t("МОИ ЗАПЕЧАТАННЫЕ"), mine.size)
        items(mine, key = { "c" + it.id }) { c -> CapsuleCard(vm, state, c) }
    }
}

@Composable
private fun CapsuleCard(vm: AppViewModel, state: UiState, c: Capsule) {
    val me = state.me.id
    val peer = state.friends.firstOrNull { it.id == c.peer(me) } ?: ru.wishka.memory.data.Demo.person(c.peer(me))
        ?: ru.wishka.memory.data.Directory.get(c.peer(me))
    val name = peer?.name ?: t("Друг")
    GlassCard(modifier = Modifier.padding(horizontal = 16.dp).fillMaxWidth()) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                if (peer != null) Avatar(peer, size = 36.dp) else Text("✉️")
                Spacer(Modifier.width(10.dp))
                Column(Modifier.weight(1f)) {
                    Text(
                        when {
                            c.fromId == me -> tf("Для %s", name)
                            else -> tf("От %s", name)
                        },
                        style = MaterialTheme.typography.labelLarge,
                        color = Palette.Ink,
                    )
                    Text(
                        if (c.sealed) tf("запечатана %s", agoTitle(minutesAgo(c.createdAt)))
                        else tf("открылась %s", agoTitle(minutesAgo(c.openedAt))),
                        style = MaterialTheme.typography.labelSmall,
                        color = Palette.Mist,
                    )
                }
                Text(if (c.sealed) "🔒" else "✦", color = Palette.Lilac)
            }
            when {
                c.text != null -> Text(c.text, style = MaterialTheme.typography.bodyLarge, color = if (c.sealed) Palette.Mist else Palette.Ink)
                else -> Text(t("Откроется, когда вы встретитесь"), style = MaterialTheme.typography.bodyMedium, color = Palette.Lilac)
            }
            // Свою можно забрать; полученную — убрать после того, как открылась
            if (c.fromId == me || !c.sealed) {
                Text(
                    if (c.fromId == me && c.sealed) t("Забрать капсулу") else t("Удалить"),
                    style = MaterialTheme.typography.labelLarge,
                    color = Palette.Mist,
                    modifier = Modifier.clip(RoundedCornerShape(50)).clickable { vm.deleteCapsule(c.id) }.padding(horizontal = 10.dp, vertical = 6.dp),
                )
            }
        }
    }
}

// ==================== «ПРОДОЛЖЕНИЕ СЛЕДУЕТ» ====================

/** Строка над текстом записи: «✦ «Дом у озера» · часть 2» — открывает серию. */
@Composable
fun SeriesLine(series: SeriesRef, onOpen: () -> Unit) {
    Row(
        Modifier.clip(RoundedCornerShape(50)).glass(RoundedCornerShape(50)).clickable(onClickLabel = t("Открыть серию"), onClick = onOpen)
            .padding(horizontal = 12.dp, vertical = 6.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text("✦ «${series.title}» · " + tf("часть %s", series.part), style = MaterialTheme.typography.labelLarge, color = Palette.Lilac, maxLines = 1)
    }
}

/** Серия целиком: части по порядку, «Ждать продолжения». */
@Composable
fun SeriesSheet(vm: AppViewModel, state: UiState, id: Long) {
    val parts = remember(state.posts, state.olderFeed, state.seriesRemote, id) { Series.parts(state.posts + state.olderFeed + state.seriesRemote, id) }
    val head = parts.firstOrNull()
    val title = parts.firstNotNullOfOrNull { it.series?.title }.orEmpty()
    val mine = parts.any { it.author.id == state.me.id }
    val following = id in state.seriesKnown
    MemoryAlertDialog(
        onDismissRequest = vm::closeSeries,
        containerColor = Palette.Night,
        title = {
            Column {
                Text("✦ $title", style = MaterialTheme.typography.titleMedium, color = Palette.Ink)
                head?.let { Text(it.author.name, style = MaterialTheme.typography.labelLarge, color = Palette.Mist) }
            }
        },
        text = {
            Column(Modifier.heightIn(max = 440.dp).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                if (parts.isEmpty()) Text(t("Загружаем части…"), style = MaterialTheme.typography.bodyMedium, color = Palette.Mist)
                parts.forEach { p ->
                    Row(
                        Modifier.fillMaxWidth().clip(RoundedCornerShape(14.dp))
                            .clickable { vm.openPost(p.id) }
                            .padding(vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Text(tf("Часть %s", p.series?.part ?: 0), style = MaterialTheme.typography.labelLarge, color = Palette.Lilac, modifier = Modifier.width(76.dp))
                        Text(postPreview(p), style = MaterialTheme.typography.bodyMedium, color = Palette.Ink, maxLines = 2, modifier = Modifier.weight(1f))
                    }
                }
                if (!mine && parts.isNotEmpty()) {
                    Text(
                        if (following) t("Вы ждёте продолжения — о новой части скажем") else t("Нажмите «Ждать продолжения» — скажем, когда выйдет новая часть"),
                        style = MaterialTheme.typography.bodyMedium,
                        color = Palette.Mist,
                        modifier = Modifier.padding(top = 6.dp),
                    )
                }
            }
        },
        confirmButton = {
            if (!mine && parts.isNotEmpty()) TextButton(onClick = { vm.toggleSeriesFollow(id) }) {
                Text(if (following) t("Не ждать") else t("Ждать продолжения"), color = Palette.Lilac)
            }
        },
        dismissButton = { TextButton(onClick = vm::closeSeries) { Text(t("Закрыть"), color = Palette.Mist) } },
    )
}

private fun postPreview(p: Post): String {
    val text = p.text.replace('\n', ' ').trim()
    return when {
        text.isNotEmpty() -> text
        p.media.isNotEmpty() -> "📷 ${p.media.size}"
        p.checkIn != null -> "${p.checkIn.emoji} ${p.checkIn.displayTitle}"
        else -> "…"
    }
}

/**
 * «Продолжение следует…» в поле записи: продолжить свою серию или начать
 * новую. onPick — выбранная серия (id = 0 — новая с этим названием).
 */
@Composable
fun SeriesPickerDialog(mine: List<SeriesRef>, onPick: (SeriesRef) -> Unit, onDismiss: () -> Unit) {
    var title by remember { mutableStateOf("") }
    MemoryAlertDialog(
        onDismissRequest = onDismiss,
        containerColor = Palette.Night,
        title = { Text(t("Продолжение следует"), style = MaterialTheme.typography.titleMedium, color = Palette.Ink) },
        text = {
            Column(Modifier.heightIn(max = 440.dp).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(
                    t("Запись станет частью серии. Читатели смогут нажать «Ждать продолжения» — и узнают, когда выйдет следующая часть."),
                    style = MaterialTheme.typography.bodyMedium,
                    color = Palette.Mist,
                )
                mine.forEach { s ->
                    Row(
                        Modifier.fillMaxWidth().clip(RoundedCornerShape(14.dp)).glass(RoundedCornerShape(14.dp))
                            .clickable { onPick(s.copy(part = s.part + 1)) }.padding(12.dp),
                    ) {
                        Column {
                            Text("✦ ${s.title}", style = MaterialTheme.typography.labelLarge, color = Palette.Ink)
                            Text(tf("Продолжить — часть %s", s.part + 1), style = MaterialTheme.typography.bodyMedium, color = Palette.Lilac)
                        }
                    }
                }
                Text(t("НОВАЯ СЕРИЯ"), style = MaterialTheme.typography.labelSmall, color = Palette.Mist, modifier = Modifier.padding(top = 4.dp))
                GlassField(title, { title = it.take(Series.MAX_TITLE) }, t("Название: «Дом у озера»"), singleLine = true)
            }
        },
        confirmButton = {
            TextButton(enabled = title.isNotBlank(), onClick = { onPick(SeriesRef(0, title.trim(), 1)) }) {
                Text(t("Начать серию"), color = Palette.Lilac)
            }
        },
        dismissButton = { TextButton(onClick = onDismiss) { Text(t("Отмена"), color = Palette.Mist) } },
    )
}

// ==================== «СОЗВЕЗДИЕ» ====================

/**
 * «Созвездие»: вы — в центре, ваши люди — звёзды вокруг. Чем больше общих
 * моментов, тем звезда ярче и ближе. Нажатие на звезду — что вас связывает.
 */
@Composable
fun ConstellationScreen(vm: AppViewModel, state: UiState, contentPadding: PaddingValues) {
    val stars = remember(state.friends, state.posts, state.chats, state.witnessed, state.capsules) {
        Constellation.build(state.me.id, state.friends, state.posts, state.chats, state.witnessed, state.capsules)
    }
    var picked by remember { mutableStateOf<Star?>(null) }
    LazyColumn(Modifier.fillMaxSize(), contentPadding = contentPadding, verticalArrangement = Arrangement.spacedBy(12.dp)) {
        item {
            Row(Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 4.dp), verticalAlignment = Alignment.CenterVertically) {
                Box(
                    Modifier.size(44.dp).clip(CircleShape).glass(CircleShape).clickable { vm.closeProfileSection() },
                    contentAlignment = Alignment.Center,
                ) { Glyph(LineIcon.Back, Palette.Ink, description = LineIcon.Back.label) }
                Spacer(Modifier.width(14.dp))
                ScreenTitle(t("Созвездие"), t("Ваши люди и общие моменты"))
            }
        }
        if (stars.isEmpty()) item {
            Text(
                t("Здесь появятся ваши друзья — звёздами. Чем больше общих моментов, тем ярче звезда."),
                style = MaterialTheme.typography.bodyLarge,
                color = Palette.Mist,
                textAlign = TextAlign.Center,
                modifier = Modifier.fillMaxWidth().padding(24.dp),
            )
        } else item {
            Sky(state.me, stars, picked) { picked = it }
        }
        picked?.let { s -> item(key = "star-" + s.user.id) { StarCard(vm, s) } }
        if (stars.isNotEmpty()) item {
            Text(
                t("Звезда ярче и ближе, когда вы встречаетесь (чек-ин «вместе с»), переписываетесь, комментируете друг друга, отмечаете на фото и открываете капсулы. Считается только на этом телефоне."),
                style = MaterialTheme.typography.bodyMedium,
                color = Palette.Mist,
                modifier = Modifier.padding(horizontal = 24.dp),
            )
        }
    }
}

@Composable
private fun Sky(me: User, stars: List<Star>, picked: Star?, onPick: (Star) -> Unit) {
    val lilac = Palette.Lilac
    val ink = Palette.Ink
    BoxWithConstraints(
        Modifier.padding(horizontal = 16.dp).fillMaxWidth().aspectRatio(1f)
            .clip(RoundedCornerShape(28.dp))
            .background(Brush.radialGradient(listOf(Palette.Night.copy(alpha = 0.6f), Palette.Night)))
            .semantics { contentDescription = t("Созвездие: ваши друзья вокруг вас") },
    ) {
        val sizePx = constraints.maxWidth.toFloat()
        Canvas(
            Modifier.fillMaxSize().pointerInput(stars) {
                detectTapGestures { tap ->
                    val c = size.width / 2f
                    stars.minByOrNull { s -> hypot(c + s.x * c * 0.9f - tap.x, c + s.y * c * 0.9f - tap.y) }
                        ?.takeIf { s -> hypot(c + s.x * c * 0.9f - tap.x, c + s.y * c * 0.9f - tap.y) < 48.dp.toPx() }
                        ?.let(onPick)
                }
            },
        ) {
            val c = size.width / 2f
            val center = Offset(c, c)
            // Нити от вас к каждому: чем больше общего, тем заметнее
            stars.forEach { s ->
                val p = Offset(c + s.x * c * 0.9f, c + s.y * c * 0.9f)
                drawLine(lilac.copy(alpha = 0.08f + 0.35f * s.brightness * s.brightness), center, p, strokeWidth = 1.dp.toPx() + 1.5.dp.toPx() * s.brightness)
            }
            stars.forEach { s ->
                val p = Offset(c + s.x * c * 0.9f, c + s.y * c * 0.9f)
                val r = 3.dp.toPx() + 7.dp.toPx() * s.brightness
                val tint = Color.hsv((s.user.hue * 360f) % 360f, 0.35f, 1f)
                drawCircle(Brush.radialGradient(listOf(tint.copy(alpha = 0.55f * s.brightness), Color.Transparent), p, r * 3.2f), r * 3.2f, p)
                drawCircle(tint.copy(alpha = 0.5f + 0.5f * s.brightness), r, p)
                if (picked?.user?.id == s.user.id) drawCircle(ink, r + 5.dp.toPx(), p, style = androidx.compose.ui.graphics.drawscope.Stroke(1.5.dp.toPx()))
            }
            // Вы — в центре
            drawCircle(Brush.radialGradient(listOf(lilac.copy(alpha = 0.6f), Color.Transparent), center, 34.dp.toPx()), 34.dp.toPx(), center)
            drawCircle(ink, 7.dp.toPx(), center)
        }
        // Имена самых ярких — подписи у звёзд
        stars.take(6).forEach { s ->
            val c = sizePx / 2f
            val x = c + s.x * c * 0.9f
            val y = c + s.y * c * 0.9f
            val density = androidx.compose.ui.platform.LocalDensity.current
            with(density) {
                Text(
                    s.user.name.substringBefore(' '),
                    style = MaterialTheme.typography.labelSmall,
                    color = ink.copy(alpha = 0.55f + 0.45f * s.brightness),
                    modifier = Modifier.padding(start = (x + 10f).toDp().coerceAtLeast(0.dp), top = (y + 6f).toDp().coerceAtLeast(0.dp)),
                )
            }
        }
        Text(
            me.name.substringBefore(' '),
            style = MaterialTheme.typography.labelSmall,
            color = ink,
            modifier = Modifier.align(Alignment.Center).padding(top = 34.dp),
        )
    }
}

@Composable
private fun StarCard(vm: AppViewModel, s: Star) {
    var capsule by remember { mutableStateOf(false) }
    GlassCard(modifier = Modifier.padding(horizontal = 16.dp).fillMaxWidth()) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Avatar(s.user, size = 40.dp)
                Spacer(Modifier.width(12.dp))
                Column(Modifier.weight(1f)) {
                    Text(s.user.name, style = MaterialTheme.typography.titleMedium, color = Palette.Ink)
                    Text(
                        if (s.lastAt > 0) tf("последний общий момент — %s", agoTitle(minutesAgo(s.lastAt))) else t("общих моментов пока нет"),
                        style = MaterialTheme.typography.labelSmall,
                        color = Palette.Mist,
                    )
                }
            }
            val facts = buildList {
                if (s.together > 0) add(tf("встречи: %s", s.together))
                if (s.messages > 0) add(tf("сообщения: %s", s.messages))
                if (s.comments > 0) add(tf("комментарии: %s", s.comments))
                if (s.tags > 0) add(tf("отметки на фото: %s", s.tags))
                if (s.capsules > 0) add(tf("открытые капсулы: %s", s.capsules))
            }
            Text(
                if (facts.isEmpty()) t("Отметьте встречу в чек-ине «вместе с» — и звезда станет ярче") else facts.joinToString(" · "),
                style = MaterialTheme.typography.bodyMedium,
                color = Palette.Ink,
            )
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                GhostButton(t("Профиль"), onClick = { vm.openPerson(s.user.id) })
                GhostButton(t("Капсула встречи"), onClick = { capsule = true })
            }
        }
    }
    if (capsule) CapsuleDialog(s.user, onSeal = { vm.sealCapsule(s.user.id, it) }, onDismiss = { capsule = false })
}
