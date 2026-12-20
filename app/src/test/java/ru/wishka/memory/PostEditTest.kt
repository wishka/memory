package ru.wishka.memory

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import ru.wishka.memory.data.Attachment
import ru.wishka.memory.data.Demo
import ru.wishka.memory.data.MediaKind
import ru.wishka.memory.data.PostEdit
import ru.wishka.memory.data.StateStore
import ru.wishka.memory.i18n.L10n
import ru.wishka.memory.i18n.Lang
import ru.wishka.memory.ui.AppViewModel

/** Правка после публикации: порядок карусели, обложка, подписи к фото. */
class PostEditTest {
    @Before
    fun russian() {
        L10n.choice = Lang.Ru
    }

    private fun photo(id: String) = Attachment(id, MediaKind.Photo, "/tmp/$id.jpg")

    @Test
    fun reorderCoverAndCaptions() {
        val list = listOf(photo("a"), photo("b"), photo("c"))
        assertEquals(listOf("b", "a", "c"), PostEdit.move(list, "a", 1).map { it.id })
        assertEquals(list, PostEdit.move(list, "a", -1))
        assertEquals(list, PostEdit.move(list, "c", 1))
        assertEquals(listOf("c", "a", "b"), PostEdit.cover(list, "c").map { it.id })
        assertEquals("x".repeat(PostEdit.MAX_CAPTION), PostEdit.caption(list, "b", "x".repeat(500))[1].caption)
        // Остаются только бывшие вложения; подписи обрезаются; новое не добавить
        val kept = PostEdit.kept(list, listOf(photo("c").copy(caption = "  Вершина  "), photo("zzz"), photo("a")))
        assertEquals(listOf("c", "a"), kept.map { it.id })
        assertEquals("Вершина", kept[0].caption)
    }

    @Test
    fun editSavesOrderAndCaptions() {
        val vm = AppViewModel(demoReplies = false)
        vm.publish("Поход", media = listOf(photo("a"), photo("b"), photo("c")))
        val post = vm.state.value.posts.first()
        val edited = PostEdit.caption(PostEdit.cover(post.media, "c"), "a", "Утро у озера")
        assertNull(vm.saveEdit(post.id, post.text, edited))
        val after = vm.state.value.posts.first { it.id == post.id }
        assertEquals(listOf("c", "a", "b"), after.media.map { it.id })
        assertEquals("Утро у озера", after.media[1].caption)
        assertTrue(after.editedAt > 0)
        // Подпись переживает сохранение
        val codec = StateStore.Codec(Demo.me)
        assertEquals("Утро у озера", codec.postOf(codec.postJson(after)).media[1].caption)
    }
}
