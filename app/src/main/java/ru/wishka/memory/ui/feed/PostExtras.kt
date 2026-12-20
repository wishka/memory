package ru.wishka.memory.ui.feed

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.ui.draw.clip
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import ru.wishka.memory.data.MediaFiles
import ru.wishka.memory.data.Post
import ru.wishka.memory.i18n.t
import ru.wishka.memory.ui.AppViewModel
import ru.wishka.memory.ui.UiState
import ru.wishka.memory.ui.components.GhostButton
import ru.wishka.memory.ui.components.GlassField
import ru.wishka.memory.ui.components.GlowButton
import ru.wishka.memory.ui.components.LineIcon
import ru.wishka.memory.ui.components.MentionSuggestions
import ru.wishka.memory.ui.components.PendingAttachments
import ru.wishka.memory.ui.components.glass
import ru.wishka.memory.ui.profile.RoundIconButton
import ru.wishka.memory.ui.theme.Palette

/**
 * Правка своей записи: текст и вложения (лишние можно убрать). Чек-ин и
 * опрос остаются как были. После сохранения у записи пометка «изменено».
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun EditPostSheet(vm: AppViewModel, post: Post) {
    val sheet = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    var text by rememberSaveable(post.id) { mutableStateOf(post.text) }
    var media by remember(post.id) { mutableStateOf(post.media) }
    var error by remember { mutableStateOf<String?>(null) }
    ModalBottomSheet(
        onDismissRequest = vm::cancelEdit,
        sheetState = sheet,
        containerColor = Palette.Night,
        contentColor = Palette.Ink,
    ) {
        Column(
            modifier = Modifier.navigationBarsPadding().imePadding().padding(bottom = 12.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            Text(
                t("Изменить запись").uppercase(),
                style = MaterialTheme.typography.labelSmall,
                color = Palette.Mist,
                modifier = Modifier.padding(horizontal = 20.dp),
            )
            GlassField(
                text, { text = it.take(2000); error = null }, t("Текст записи"),
                maxLines = 10,
                modifier = Modifier.padding(horizontal = 16.dp).fillMaxWidth().glass(RoundedCornerShape(18.dp)),
            )
            MentionSuggestions(text, { text = it.take(2000) }, Modifier.padding(horizontal = 16.dp))
            // Фото и видео: порядок (первое — обложка), подписи, убрать; документы — как раньше
            val visual = media.filter { it.kind != ru.wishka.memory.data.MediaKind.Document }
            if (visual.size > 1 || visual.any { it.caption.isNotEmpty() }) {
                Text(
                    t("Первое фото — обложка. Стрелками — порядок, под фото — подпись."),
                    style = MaterialTheme.typography.bodyMedium,
                    color = Palette.Mist,
                    modifier = Modifier.padding(horizontal = 20.dp),
                )
            }
            visual.forEachIndexed { i, item ->
                EditMediaRow(
                    item, cover = i == 0, first = i == 0, last = i == visual.lastIndex,
                    onMove = { by -> media = ru.wishka.memory.data.PostEdit.move(media, item.id, by) },
                    onCover = { media = ru.wishka.memory.data.PostEdit.cover(media, item.id) },
                    onCaption = { c -> media = ru.wishka.memory.data.PostEdit.caption(media, item.id, c) },
                    onRemove = { media = media.filterNot { it.id == item.id } },
                )
            }
            PendingAttachments(media.filter { it.kind == ru.wishka.memory.data.MediaKind.Document }, onRemove = { item -> media = media - item })
            if (post.checkIn != null || post.poll != null) {
                Text(
                    t("Чек-ин и опрос остаются как были."),
                    style = MaterialTheme.typography.bodyMedium,
                    color = Palette.Mist,
                    modifier = Modifier.padding(horizontal = 20.dp),
                )
            }
            error?.let {
                Text(it, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.error, modifier = Modifier.padding(horizontal = 20.dp))
            }
            Row(Modifier.padding(horizontal = 16.dp), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                GhostButton(t("Отмена"), onClick = vm::cancelEdit)
                GlowButton(t("Сохранить"), onClick = {
                    val removed = post.media.filter { a -> media.none { it.id == a.id } }
                    error = vm.saveEdit(post.id, text, media)
                    // Убранные фото и видео больше не нужны — их копии удаляются с телефона
                    if (error == null) removed.forEach { MediaFiles.delete(it) }
                })
            }
        }
    }
}

/**
 * Одно фото или видео в правке: миниатюра, «Обложка» у первого, стрелки
 * порядка, «Сделать обложкой», подпись и «убрать».
 */
@Composable
private fun EditMediaRow(
    item: ru.wishka.memory.data.Attachment,
    cover: Boolean,
    first: Boolean,
    last: Boolean,
    onMove: (Int) -> Unit,
    onCover: () -> Unit,
    onCaption: (String) -> Unit,
    onRemove: () -> Unit,
) {
    Row(
        Modifier.padding(horizontal = 16.dp).fillMaxWidth(),
        horizontalArrangement = Arrangement.spacedBy(10.dp),
        verticalAlignment = Alignment.Top,
    ) {
        Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(4.dp)) {
            ru.wishka.memory.ui.components.MediaTile(item, Modifier.size(72.dp).clip(RoundedCornerShape(12.dp)), maxSide = 256)
            if (cover) Text(t("Обложка"), style = MaterialTheme.typography.labelSmall, color = Palette.Lilac)
        }
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            GlassField(
                item.caption, onCaption, t("Подпись к фото"),
                singleLine = false, maxLines = 3,
                modifier = Modifier.fillMaxWidth().glass(RoundedCornerShape(14.dp)),
            )
            Row(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.CenterVertically) {
                EditChip(LineIcon.Back, t("Левее"), enabled = !first) { onMove(-1) }
                EditChip(LineIcon.Forward, t("Правее"), enabled = !last) { onMove(1) }
                if (!cover) {
                    Text(
                        t("Сделать обложкой"),
                        style = MaterialTheme.typography.labelLarge,
                        color = Palette.Lilac,
                        modifier = Modifier.clip(RoundedCornerShape(50)).clickable(onClick = onCover).padding(horizontal = 8.dp, vertical = 6.dp),
                    )
                }
                Spacer(Modifier.weight(1f))
                EditChip(LineIcon.Close, t("Убрать"), enabled = true, onClick = onRemove)
            }
        }
    }
}

@Composable
private fun EditChip(icon: LineIcon, label: String, enabled: Boolean, onClick: () -> Unit) {
    androidx.compose.foundation.layout.Box(
        Modifier.size(36.dp).clip(CircleShape).glass(CircleShape)
            .clickable(enabled = enabled, onClickLabel = label, onClick = onClick),
        contentAlignment = Alignment.Center,
    ) {
        ru.wishka.memory.ui.components.Glyph(icon, if (enabled) Palette.Ink else Palette.Mist.copy(alpha = 0.4f), size = 18.dp, description = label)
    }
}

/**
 * Запись, открытая по ссылке: отдельным экраном, с обсуждением и
 * «нравится». Назад — туда, где были.
 */
@Composable
fun PostScreen(vm: AppViewModel, state: UiState, post: Post, contentPadding: PaddingValues) {
    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = contentPadding,
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        item {
            Row(
                modifier = Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 4.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                RoundIconButton(LineIcon.Back, Palette.Ink) { vm.closePost() }
                Spacer(Modifier.width(14.dp))
                Text(t("Запись").uppercase(), style = MaterialTheme.typography.headlineSmall, color = Palette.Ink)
            }
        }
        item {
            val mine = post.author.id == state.me.id
            PostCard(
                post,
                onLike = { vm.likeAny(post.id) },
                friend = if (mine) null else state.friendState(post.author.id),
                onFriend = { vm.toggleFriend(post.author.id) },
                onAuthor = { vm.closePost(); vm.openPerson(post.author.id) },
                onComments = { vm.openComments(post.id) },
                onOpenMedia = vm::openMedia,
                onVote = { vm.votePost(post.id, it) },
                onReport = if (mine) null else ({ vm.reportPost(post) }),
            )
        }
    }
}
