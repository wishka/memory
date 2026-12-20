package ru.wishka.memory

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import ru.wishka.memory.data.Demo
import ru.wishka.memory.data.Moment
import ru.wishka.memory.data.Moments
import ru.wishka.memory.data.StateStore
import ru.wishka.memory.i18n.L10n
import ru.wishka.memory.i18n.Lang
import ru.wishka.memory.ui.AppViewModel

/** «Мгновения»: мысль на сутки над чатами, ответ — в личку. */
class MomentNotesTest {
    @Before
    fun russian() {
        L10n.choice = Lang.Ru
    }

    @Test
    fun activeKeepsFreshOnePerPerson() {
        val now = 100 * Moments.TTL_MS
        val list = listOf(
            Moment(2, "старое", createdAt = now - Moments.TTL_MS - 1),
            Moment(4, "первое", createdAt = now - 5000),
            Moment(4, "новое", createdAt = now - 1000),
            Moment(6, "", "☕", now - 2000),
        )
        assertEquals(listOf("новое", ""), Moments.active(list, now).map { it.text })
        assertEquals("☕", Moments.title(list[3]))
        assertEquals("↩ «☕»\nи мне налей", Moments.reply(list[3], "  и мне налей "))
    }

    @Test
    fun setReplyAndSave() {
        val vm = AppViewModel(demoReplies = false)
        // Демо: мгновения друзей уже есть
        assertTrue(vm.state.value.momentsShown.isNotEmpty())
        assertEquals("Напишите пару слов", vm.setMoment("  "))
        assertEquals("Не длиннее 60 знаков", vm.setMoment("x".repeat(61)))
        assertNull(vm.setMoment(" Еду к морю ", "🌊"))
        assertEquals("🌊 Еду к морю", Moments.title(vm.state.value.myMomentShown!!))
        // Переживает сохранение
        val codec = StateStore.Codec(Demo.me)
        val back = codec.snapshot(JSONObject(codec.json(vm.snapshot()).toString()))
        assertEquals(vm.state.value.myMoment, back.myMoment)
        // Ответ — в переписку с цитатой
        val m = vm.state.value.momentsShown.first()
        assertNull(vm.replyToMoment(m, "Круто!"))
        val chat = vm.state.value.chats.first { it.peer.id == m.userId }
        assertTrue(chat.messages.last().text.startsWith("↩ «${Moments.title(m)}»"))
        vm.clearMoment()
        assertNull(vm.state.value.myMomentShown)
    }
}
