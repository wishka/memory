package ru.wishka.memory.ui.feed

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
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
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import ru.wishka.memory.data.CustomFeed
import ru.wishka.memory.data.FeedChoice
import ru.wishka.memory.data.FeedRank
import ru.wishka.memory.data.Post
import ru.wishka.memory.data.PostFilter
import ru.wishka.memory.data.Star
import ru.wishka.memory.i18n.t
import ru.wishka.memory.i18n.tf
import ru.wishka.memory.ui.AppViewModel
import ru.wishka.memory.ui.UiState
import ru.wishka.memory.ui.components.GhostButton
import ru.wishka.memory.ui.components.GlassCard
import ru.wishka.memory.ui.components.GlassField
import ru.wishka.memory.ui.components.glass
import ru.wishka.memory.ui.theme.Palette
import ru.wishka.memory.ui.components.MemoryAlertDialog

/** Записи выбранной ленты («Для вас» или своей) — уже по порядку. */
fun rankedFeed(state: UiState, choice: FeedChoice, stars: List<Star>): List<Post> {
    val explore = state.exploreVisible
    return when (choice) {
        FeedChoice.Friends -> state.feedWithOlder
        FeedChoice.ForYou -> FeedRank.forYou(state.feedWithOlder, explore, state.following, FeedRank.closeness(stars), System.currentTimeMillis())
        is FeedChoice.Custom -> state.customFeeds.firstOrNull { it.id == choice.id }
            ?.let { FeedRank.custom(state.feedWithOlder, explore, it) }.orEmpty()
    }
}

/** «Друзья · Для вас · свои ленты · ＋»: какую ленту смотреть. */
@Composable
fun FeedChoiceRow(vm: AppViewModel, state: UiState) {
    val current = FeedChoice.of(state.feedChoice)
    LazyRow(contentPadding = PaddingValues(horizontal = 16.dp), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        item { ChoiceChip(t("Друзья"), current == FeedChoice.Friends) { vm.chooseFeed(FeedChoice.Friends) } }
        item { ChoiceChip(t("Для вас"), current == FeedChoice.ForYou) { vm.chooseFeed(FeedChoice.ForYou) } }
        items(state.customFeeds, key = { it.id }) { f ->
            val on = current == FeedChoice.Custom(f.id)
            // Нажатие на открытую свою ленту — править правила
            ChoiceChip(f.name, on) { if (on) vm.openFeedEditor(f.id) else vm.chooseFeed(FeedChoice.Custom(f.id)) }
        }
        if (state.customFeeds.size < FeedRank.MAX_FEEDS) item { ChoiceChip("＋ " + t("Своя лента"), false) { vm.openFeedEditor() } }
    }
}

@Composable
private fun ChoiceChip(title: String, on: Boolean, onClick: () -> Unit) {
    Text(
        title,
        style = MaterialTheme.typography.labelLarge,
        color = if (on) Palette.Lilac else Palette.Ink,
        maxLines = 1,
        modifier = Modifier.clip(RoundedCornerShape(50))
            .glass(RoundedCornerShape(50), strong = on)
            .clickable(role = Role.Tab, onClick = onClick)
            .semantics { selected = on }
            .padding(horizontal = 14.dp, vertical = 8.dp),
    )
}

/** Своя лента пуста или «Для вас» пока не из чего собрать. */
@Composable
fun FeedEmptyCard(vm: AppViewModel, choice: FeedChoice) {
    GlassCard(modifier = Modifier.padding(horizontal = 16.dp).fillMaxWidth()) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text(
                if (choice is FeedChoice.Custom) t("Пока ничего не подходит под правила этой ленты") else t("Пока здесь пусто — подпишитесь на людей или загляните позже"),
                style = MaterialTheme.typography.bodyLarge,
                color = Palette.Ink,
            )
            if (choice is FeedChoice.Custom) GhostButton(t("Изменить правила"), onClick = { vm.openFeedEditor(choice.id) })
        }
    }
}

/** «Почему я это вижу»: причины, по которым запись в этой ленте. */
@Composable
fun WhyDialog(vm: AppViewModel, state: UiState, post: Post, stars: List<Star>) {
    val choice = FeedChoice.of(state.feedChoice)
    val custom = (choice as? FeedChoice.Custom)?.let { c -> state.customFeeds.firstOrNull { it.id == c.id } }
    val reasons = FeedRank.why(
        post, choice, state.me.id, state.following, FeedRank.closeness(stars), custom, state.feedMark, System.currentTimeMillis(),
    )
    MemoryAlertDialog(
        onDismissRequest = vm::closeWhy,
        containerColor = Palette.Night,
        title = { Text(t("Почему я это вижу"), style = MaterialTheme.typography.titleMedium, color = Palette.Ink) },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                reasons.forEach { Text("✦ $it", style = MaterialTheme.typography.bodyLarge, color = Palette.Ink) }
                Text(
                    t("Ленту собирает телефон: по вашим подпискам, общим моментам и правилам своих лент. Рекламы и скрытых правил нет."),
                    style = MaterialTheme.typography.bodyMedium,
                    color = Palette.Mist,
                )
            }
        },
        confirmButton = { TextButton(onClick = vm::closeWhy) { Text(t("Понятно"), color = Palette.Lilac) } },
    )
}

/** Своя лента: название и правила — люди, типы записей, теги. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun FeedEditorDialog(vm: AppViewModel, state: UiState, existing: CustomFeed?) {
    var name by remember(existing?.id) { mutableStateOf(existing?.name.orEmpty()) }
    var people by remember(existing?.id) { mutableStateOf(existing?.people.orEmpty()) }
    var kinds by remember(existing?.id) { mutableStateOf(existing?.kinds.orEmpty()) }
    var tags by remember(existing?.id) { mutableStateOf(existing?.tags?.joinToString(", ") { "#$it" }.orEmpty()) }
    var error by remember { mutableStateOf<String?>(null) }
    MemoryAlertDialog(
        onDismissRequest = vm::closeFeedEditor,
        containerColor = Palette.Night,
        title = { Text(if (existing == null) t("Своя лента") else t("Правила ленты"), style = MaterialTheme.typography.titleMedium, color = Palette.Ink) },
        text = {
            Column(Modifier.heightIn(max = 480.dp).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                GlassField(name, { name = it.take(FeedRank.MAX_NAME); error = null }, t("Название: «Горы»"), singleLine = true)
                Text(t("ЛЮДИ (пусто — все)"), style = MaterialTheme.typography.labelSmall, color = Palette.Mist)
                FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    state.friends.forEach { f ->
                        ChoiceChip(f.name.substringBefore(' '), f.id in people) {
                            people = if (f.id in people) people - f.id else people + f.id
                            error = null
                        }
                    }
                }
                Text(t("ЗАПИСИ (пусто — любые)"), style = MaterialTheme.typography.labelSmall, color = Palette.Mist)
                FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    PostFilter.entries.forEach { k ->
                        ChoiceChip(t(k.title), k in kinds) {
                            kinds = if (k in kinds) kinds - k else kinds + k
                            error = null
                        }
                    }
                }
                Text(t("ТЕГИ (пусто — любые)"), style = MaterialTheme.typography.labelSmall, color = Palette.Mist)
                GlassField(tags, { tags = it.take(200); error = null }, t("#горы, #море"), singleLine = true)
                error?.let { Text(it, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.error) }
                if (existing != null) {
                    Text(
                        t("Удалить ленту"),
                        style = MaterialTheme.typography.labelLarge,
                        color = Palette.PearlPink,
                        modifier = Modifier.clip(RoundedCornerShape(50)).clickable { vm.deleteCustomFeed(existing.id) }.padding(vertical = 6.dp),
                    )
                }
            }
        },
        confirmButton = {
            TextButton(onClick = {
                error = vm.saveCustomFeed(CustomFeed(existing?.id ?: 0, name, people, kinds, FeedRank.parseTags(tags)))
            }) { Text(t("Сохранить"), color = Palette.Lilac) }
        },
        dismissButton = { TextButton(onClick = vm::closeFeedEditor) { Text(t("Отмена"), color = Palette.Mist) } },
    )
}
