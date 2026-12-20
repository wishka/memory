package ru.wishka.memory

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import ru.wishka.memory.data.LiveChat
import ru.wishka.memory.data.LiveRoom
import ru.wishka.memory.data.RoomMessage
import ru.wishka.memory.data.net.RtEvent
import ru.wishka.memory.i18n.L10n
import ru.wishka.memory.i18n.Lang
import ru.wishka.memory.ui.AppViewModel

/** Живой чат группы: общий разговор участников, сразу у всех на связи. */
class LiveRoomTest {
    @Before
    fun russian() {
        L10n.choice = Lang.Ru
    }

    @Test
    fun mergeKeepsOrderAndReplacesPending() {
        val me = 1
        val room = LiveRoom(7, listOf(RoomMessage(10, 7, 2, "привет", 100), RoomMessage(-1, 7, me, "и тебе", 200, pending = true)))
        // Сервер вернул своё — ожидающее заменилось; чужое — по номеру
        val merged = LiveChat.merge(room, listOf(RoomMessage(12, 7, me, "и тебе", 210), RoomMessage(11, 7, 3, "всем", 205), RoomMessage(10, 7, 2, "привет", 100)), me)
        assertEquals(listOf(10L, 11L, 12L), merged.messages.map { it.id })
        assertEquals(12L, LiveChat.lastId(merged))
        // Ожидающие — в конце, пока не дошли
        val waiting = LiveChat.merge(merged, listOf(RoomMessage(-2, 7, me, "ещё", 300, pending = true)), me)
        assertEquals(-2L, waiting.messages.last().id)
        assertEquals(12L, LiveChat.lastId(waiting))
    }

    @Test
    fun onlyMembersTalkAndEventsArrive() {
        val vm = AppViewModel(demoReplies = false)
        val joined = vm.state.value.groups.first { it.joined }
        vm.openRoom(joined.id)
        val room = vm.state.value.liveRoom!!
        assertEquals(joined.id, room.communityId)
        assertNull(vm.sayInRoom("Пробежка в 8?"))
        assertEquals("Пробежка в 8?", vm.state.value.liveRoom!!.messages.last().text)
        assertEquals("Не длиннее 1000 знаков", vm.sayInRoom("x".repeat(1001)))
        // Событие живого канала — в открытый чат
        vm.onRealtime(RtEvent.CommunityChat(joined.id, JSONObject().put("id", 500).put("community", joined.id).put("author", 2).put("text", "Я за!").put("sentAt", 1000)))
        assertTrue(vm.state.value.liveRoom!!.messages.any { it.text == "Я за!" })
        vm.onRealtime(RtEvent.CommunityChat(joined.id, null, deleted = 500))
        assertTrue(vm.state.value.liveRoom!!.messages.none { it.id == 500L })
        // Своё — удалить
        val mine = vm.state.value.liveRoom!!.messages.last()
        vm.deleteRoomMessage(mine.id)
        assertTrue(vm.state.value.liveRoom!!.messages.isEmpty())
        vm.closeRoom()
        assertNull(vm.state.value.liveRoom)
        // Не вступил — не открыть
        vm.state.value.groups.firstOrNull { !it.joined }?.let { g ->
            vm.openRoom(g.id)
            assertNull(vm.state.value.liveRoom)
        }
    }
}
