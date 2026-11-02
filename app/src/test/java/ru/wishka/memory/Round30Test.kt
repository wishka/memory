package ru.wishka.memory

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import ru.wishka.memory.data.Chat
import ru.wishka.memory.data.CheckIn
import ru.wishka.memory.data.Demo
import ru.wishka.memory.data.PERSONAL_CHAT_ID
import ru.wishka.memory.data.PollDraft
import ru.wishka.memory.data.SharedFrom
import ru.wishka.memory.data.StateStore
import ru.wishka.memory.data.Story
import ru.wishka.memory.i18n.L10n
import ru.wishka.memory.i18n.Lang
import ru.wishka.memory.ui.AppViewModel

/** Раунд 30: запись, история и PRISM уходят в переписку и «Личное» целиком, а не ссылкой. */
class Round30Test {
    private var now = 1_800_000_000_000L

    @Before
    fun setUp() {
        L10n.choice = Lang.Ru
    }

    private fun vm() = AppViewModel(clock = { now }, demoReplies = false).also { it.setAccount("anna", "Анна") }

    private fun personal(vm: AppViewModel): Chat = vm.state.value.chats.single { it.personal }

    @Test
    fun postGoesWhole() {
        val vm = vm()
        val post = vm.state.value.posts.first { it.text.isNotBlank() && it.repostOf == null && !it.author.closed }
        vm.openSendToChat(post.id)
        vm.sendPostToChat(post.id, PERSONAL_CHAT_ID)
        val m = personal(vm).messages.last()
        assertEquals(post.text, m.text)
        assertEquals(post.media.size, m.attachments.size)
        val sh = m.shared!!
        assertEquals(SharedFrom.POST, sh.kind)
        assertEquals(post.id, sh.sourceId)
        assertEquals(post.author.name, sh.authorName)
        assertNull("не ссылка", m.post)
        assertNull(vm.state.value.sharingPostId)
        assertEquals("Сохранено в «Личное»", vm.state.value.notice)
    }

    @Test
    fun checkInAndPollTravelWithPost() {
        val vm = vm()
        vm.publish("", checkIn = CheckIn("film", "🎬", "Смотрю фильм", subject = "Дюна"), poll = PollDraft("Как?", listOf("Да", "Нет")))
        val post = vm.state.value.posts.first { it.author.id == vm.state.value.me.id }
        vm.votePost(post.id, 0)
        val chat = vm.state.value.chats.first { !it.personal && !it.isGroup && !it.secret }
        vm.sendPostToChat(post.id, chat.id, "смотри")
        val msgs = vm.state.value.chats.first { it.id == chat.id }.messages.takeLast(2)
        assertEquals("смотри", msgs[0].text)
        val m = msgs[1]
        assertEquals("Дюна", m.shared?.checkIn?.subject)
        val poll = m.poll!!
        assertEquals("Как?", poll.question)
        assertEquals("голоса не переносятся", 0, poll.total)
        assertFalse(poll.voted)
    }

    @Test
    fun closedProfileAndForeignStoryOnlyToPersonal() {
        val vm = vm()
        val me = vm.state.value.me.id
        assertTrue(vm.canShareToOthers(SharedFrom.STORY, me, false))
        assertFalse(vm.canShareToOthers(SharedFrom.STORY, me + 1, false))
        assertFalse(vm.canShareToOthers(SharedFrom.POST, me + 1, true))
        assertTrue(vm.canShareToOthers(SharedFrom.POST, me + 1, false))
        val friend = vm.state.value.following.first()
        val story = Story(77_001, friend, now - 1000, text = "закат", bg = 2)
        vm.restore(vm.snapshot().copy(stories = vm.state.value.stories + story))
        val chat = vm.state.value.chats.first { !it.personal && !it.isGroup }
        val before = chat.messages.size
        vm.sendStoryToChat(story.id, chat.id)
        assertEquals("чужую историю — не в переписку", before, vm.state.value.chats.first { it.id == chat.id }.messages.size)
        vm.sendStoryToChat(story.id, PERSONAL_CHAT_ID)
        val m = personal(vm).messages.last()
        assertEquals(SharedFrom.STORY, m.shared?.kind)
        assertEquals(story.text, m.text)
    }

    @Test
    fun prismGoesWholeAndOpensOriginal() {
        val vm = vm()
        val p = vm.state.value.prisms.first { !it.author.closed }
        vm.openSharePrism(p.id)
        assertEquals(p.id, vm.state.value.sharingPrismId)
        vm.sendPrismToChat(p.id, PERSONAL_CHAT_ID)
        assertNull(vm.state.value.sharingPrismId)
        val sh = personal(vm).messages.last().shared!!
        assertEquals(SharedFrom.PRISM, sh.kind)
        assertEquals(p.music, sh.music)
        vm.openShared(sh)
        assertEquals("Сохранено в «Личное»", vm.state.value.notice)
        vm.openShared(sh.copy(kind = SharedFrom.POST, sourceId = 987654321L))
        assertEquals("Оригинала уже нет — копия осталась здесь", vm.state.value.notice)
    }

    @Test
    fun sharedSurvivesSaving() {
        val vm = vm()
        val post = vm.state.value.posts.first { !it.author.closed && it.repostOf == null }
        vm.savePostToPersonal(post.id)
        val json = StateStore.Codec(Demo.me).json(vm.snapshot())
        val back = vm()
        back.restore(StateStore.Codec(Demo.me).snapshot(json))
        val sh = personal(back).messages.last().shared!!
        assertEquals(post.id, sh.sourceId)
        assertEquals(post.author.id, sh.authorId)
        assertEquals(post.author.name, sh.authorName)
    }

    @Test
    fun secretChatGetsNoOpenFields() {
        val vm = vm()
        val plain = vm.state.value.chats.first { !it.personal && !it.isGroup }
        vm.setSecret(plain.id, true)
        val chat = vm.state.value.chats.first { it.id == plain.id }
        assertTrue(chat.secret)
        vm.publish("", checkIn = CheckIn("film", "🎬", "Смотрю фильм", subject = "Дюна"), poll = PollDraft("Как?", listOf("Да", "Нет")))
        val post = vm.state.value.posts.first { it.author.id == vm.state.value.me.id }
        vm.sendPostToChat(post.id, chat.id)
        val m = vm.state.value.chats.first { it.id == chat.id }.messages.last()
        assertNull(m.shared)
        assertNull(m.poll)
        assertTrue(m.text.contains("Дюна") && m.text.contains("• Да"))
    }

    @Test
    fun closedFlagComesFromServer() {
        val u = ru.wishka.memory.data.Directory.remember(org.json.JSONObject().put("id", 990_001).put("name", "Ира").put("handle", "ira").put("closed", true))
        assertTrue(u?.closed == true)
    }
}
