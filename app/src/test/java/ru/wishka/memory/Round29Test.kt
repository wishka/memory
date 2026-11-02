package ru.wishka.memory

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import ru.wishka.memory.data.Chat
import ru.wishka.memory.data.Demo
import ru.wishka.memory.data.PERSONAL_CHAT_ID
import ru.wishka.memory.data.StateStore
import ru.wishka.memory.i18n.L10n
import ru.wishka.memory.i18n.Lang
import ru.wishka.memory.ui.AppViewModel

/** Раунд 29: «Личное» — переписка с самим собой. Без сервера; с сервером — интеграционная проверка. */
class Round29Test {
    private var now = 1_800_000_000_000L

    @Before
    fun setUp() {
        L10n.choice = Lang.Ru
    }

    private fun vm() = AppViewModel(clock = { now }, demoReplies = false).also { it.setAccount("anna", "Анна") }

    private fun personal(vm: AppViewModel): Chat = vm.state.value.chats.single { it.personal }

    @Test
    fun everyoneHasPersonal() {
        val vm = vm()
        val p = personal(vm)
        assertEquals(PERSONAL_CHAT_ID, p.id)
        assertEquals("Личное", p.shown.name)
        // Повторно — не удваивается
        vm.ensurePersonal()
        assertEquals(1, vm.state.value.chats.count { it.personal })
        // Удалить нельзя — только очистить
        vm.send(PERSONAL_CHAT_ID, "купить хлеб")
        vm.deleteChat(PERSONAL_CHAT_ID)
        assertTrue(personal(vm).messages.isEmpty())
        assertEquals(1, vm.state.value.chats.count { it.personal })
    }

    @Test
    fun saveMessageAndPostToPersonal() {
        val vm = vm()
        val chat = vm.state.value.chats.first { !it.personal && !it.isGroup && it.messages.isNotEmpty() }
        val msg = chat.messages.first()
        vm.saveToPersonal(chat.id, msg.id)
        val saved = personal(vm).messages.last()
        assertEquals(msg.text, saved.text)
        assertTrue(saved.fromMe)
        assertTrue(saved.forwardedFrom != null)
        // Переписка не открылась — только подсказка
        assertEquals(null, vm.state.value.openChatId)
        assertEquals("Сохранено в «Личное»", vm.state.value.notice)
        val post = vm.state.value.posts.first()
        vm.savePostToPersonal(post.id)
        assertEquals(post.id, personal(vm).messages.last().shared?.sourceId)
    }

    @Test
    fun personalSurvivesSaving() {
        val vm = vm()
        vm.send(PERSONAL_CHAT_ID, "заметка")
        val c = StateStore.Codec(Demo.me)
        val json = c.json(vm.snapshot())
        val back = vm()
        back.restore(StateStore.Codec(Demo.me).snapshot(json))
        assertEquals(1, back.state.value.chats.count { it.personal })
        assertEquals("заметка", personal(back).messages.last().text)
    }
}
