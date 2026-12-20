package ru.wishka.memory

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import ru.wishka.memory.data.Demo
import ru.wishka.memory.data.NoteItem
import ru.wishka.memory.data.ReaderNote
import ru.wishka.memory.data.ReaderNotes
import ru.wishka.memory.data.StateStore
import ru.wishka.memory.data.net.NetError
import ru.wishka.memory.i18n.L10n
import ru.wishka.memory.i18n.Lang
import ru.wishka.memory.ui.AppViewModel

/** «Заметки читателей»: проверка текста, оценки до ответа сервера, запись под постом. */
class ReaderNotesTest {
    @Before
    fun russian() {
        L10n.choice = Lang.Ru
    }

    private fun note(helpful: Int, unhelpful: Int, rating: Boolean? = null, id: Long = 1) =
        NoteItem(id, "Контекст к записи", "", 0, helpful, unhelpful, helpful >= 3 && helpful >= 2 * unhelpful, mine = false, canRate = true, rating = rating)

    @Test
    fun checksTextAndSource() {
        assertNotNull(ReaderNotes.problem("Коротко", ""))
        assertNotNull(ReaderNotes.problem("x".repeat(501), ""))
        assertNotNull(ReaderNotes.problem("Достаточно длинная заметка", "javascript:alert(1)"))
        assertNull(ReaderNotes.problem("Достаточно длинная заметка", ""))
        assertNull(ReaderNotes.problem("Достаточно длинная заметка", "https://example.org/a?b=1"))
        assertEquals("example.org", ReaderNotes.host("https://www.example.org/path?q=1"))
    }

    @Test
    fun ratingRightAwayAndShownRule() {
        // Третье «полезно» — заметку показывают
        val third = ReaderNotes.rated(note(2, 0), true)
        assertEquals(3, third.helpful)
        assertTrue(third.shown)
        assertEquals(true, third.rating)
        // Передумал: «бесполезно» вместо «полезно»
        val flipped = ReaderNotes.rated(third, false)
        assertEquals(2, flipped.helpful)
        assertEquals(1, flipped.unhelpful)
        assertFalse(flipped.shown)
        // Снял оценку
        val cleared = ReaderNotes.rated(flipped, null)
        assertEquals(0, cleared.unhelpful)
        assertNull(cleared.rating)
        // «Бесполезно» перевешивает
        assertFalse(ReaderNotes.rated(note(4, 2), false).shown)
        // Показанные сверху
        val sorted = ReaderNotes.sorted(listOf(note(1, 0, id = 1), note(5, 0, id = 2), note(2, 0, id = 3)))
        assertEquals(listOf(2L, 3L, 1L), sorted.map { it.id })
    }

    @Test
    fun parsesServerNoteAndKeepsItWithPost() {
        val n = ReaderNotes.parse(
            JSONObject().put("id", 7).put("text", "Высота уточнена в 2020").put("source", "https://example.org")
                .put("helpful", 3).put("unhelpful", 1).put("shown", true).put("mine", false).put("canRate", true).put("rating", "helpful"),
        )
        assertEquals(true, n.rating)
        assertTrue(n.shown)
        assertEquals(false, ReaderNotes.parse(JSONObject().put("rating", "unhelpful")).rating)
        assertNull(ReaderNotes.parse(JSONObject().put("rating", JSONObject.NULL)).rating)

        val codec = StateStore.Codec(Demo.me)
        val post = Demo.posts.first().copy(note = ReaderNote(7, "Высота уточнена в 2020", "https://example.org"))
        val back = codec.postOf(JSONObject(codec.postJson(post).toString()))
        assertEquals(post.note, back.note)
        assertNull(codec.postOf(JSONObject(codec.postJson(post.copy(note = null)).toString())).note)
    }

    @Test
    fun serverErrorsInWords() {
        assertEquals("Не больше 5 заметок в сутки", ReaderNotes.errorText(NetError(NetError.Kind.Client, 429, """{"error":"Не больше 5 заметок в сутки"}""")))
        assertEquals("Нет связи", ReaderNotes.errorText(NetError(NetError.Kind.Offline)))
        assertEquals("Не получилось", ReaderNotes.errorText(IllegalStateException("boom")))
    }

    @Test
    fun demoHasNoNotes() {
        val vm = AppViewModel(demoReplies = false)
        val post = vm.state.value.posts.first()
        assertFalse(vm.canNote(post))
        vm.openNotes(post.id)
        val sheet = vm.state.value.notesSheet!!
        assertFalse(sheet.loading)
        assertNotNull(sheet.error)
        vm.closeNotes()
        assertNull(vm.state.value.notesSheet)
    }
}
