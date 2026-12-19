package ru.wishka.memory

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import ru.wishka.memory.data.Demo
import ru.wishka.memory.data.PollDraft
import ru.wishka.memory.data.PostDraft
import ru.wishka.memory.data.SharedPlace
import ru.wishka.memory.data.StateStore
import ru.wishka.memory.data.activity
import ru.wishka.memory.data.checkIn
import ru.wishka.memory.data.saved
import ru.wishka.memory.i18n.L10n
import ru.wishka.memory.i18n.Lang
import ru.wishka.memory.ui.AppViewModel

/** Черновики (на телефоне) и отложенные записи (выходят сами). */
class DraftsTest {
    @Before
    fun russian() {
        L10n.choice = Lang.Ru
    }

    @Test
    fun draftsReplaceKeepLimitAndSurviveSaving() {
        val a = PostDraft(1, "Первый", savedAt = 10)
        val b = PostDraft(2, "", poll = PollDraft("Куда?", listOf("Горы", "Море")), place = SharedPlace(55.0, 37.0, "Парк"), savedAt = 20)
        var list = emptyList<PostDraft>().saved(a).saved(b)
        assertEquals(listOf(2L, 1L), list.map { it.id })
        // Тот же черновик — заменяется и поднимается наверх
        list = list.saved(a.copy(text = "Первый, правка"))
        assertEquals(listOf(1L, 2L), list.map { it.id })
        assertEquals("Первый, правка", list.first().text)
        // Пустой не сохраняется; больше предела — старые уходят
        assertEquals(list, list.saved(PostDraft(3, "  ")))
        val many = (1..40L).fold(emptyList<PostDraft>()) { acc, i -> acc.saved(PostDraft(i, "№$i")) }
        assertEquals(PostDraft.LIMIT, many.size)
        assertEquals(40L, many.first().id)
        assertEquals("📊 Куда?", b.preview)

        // Сохранение на диск: опрос, место и чек-ин на месте
        val vm = AppViewModel(demoReplies = false)
        val run = activity("run")!!.checkIn("Парк", 5.0)
        vm.saveDraft(b)
        vm.saveDraft(PostDraft(5, "С чек-ином", checkIn = run))
        val codec = StateStore.Codec(Demo.me)
        val back = codec.snapshot(JSONObject(codec.json(vm.snapshot()).toString())).drafts
        assertEquals(listOf(5L, 2L), back.map { it.id })
        assertEquals(run, back[0].checkIn)
        assertEquals(b.poll, back[1].poll)
        assertEquals(b.place, back[1].place)
        vm.deleteDraft(5)
        assertEquals(listOf(2L), vm.state.value.drafts.map { it.id })
    }

    @Test
    fun scheduledPostWaitsAndPublishesNow() {
        val vm = AppViewModel(demoReplies = false)
        val inHour = System.currentTimeMillis() + 60 * 60_000L
        vm.publish("Завтра расскажу", publishAt = inHour)
        val s = vm.state.value
        val post = s.posts.first()
        assertEquals(inHour, post.publishAt)
        // Не в ленте и не на своей странице — в «Запланированных»
        assertFalse(s.feed.any { it.id == post.id })
        assertFalse(s.postsOf(s.me.id).any { it.id == post.id })
        assertEquals(listOf(post.id), s.scheduledPosts.map { it.id })
        // Ушла бы на сервер с publishAt
        assertEquals(inHour, StateStore.Codec(Demo.me).postJson(post).getLong("publishAt"))

        vm.publishNow(post.id)
        val after = vm.state.value
        assertTrue(after.feed.any { it.id == post.id })
        assertTrue(after.scheduledPosts.isEmpty())

        // Чек-ин не откладывается; время в прошлом — обычная запись
        vm.publish("", checkIn = activity("run")!!.checkIn("Парк", 3.0), publishAt = inHour)
        assertEquals(0L, vm.state.value.posts.first().publishAt)
        vm.publish("Сейчас", publishAt = System.currentTimeMillis() - 1000)
        assertEquals(0L, vm.state.value.posts.first().publishAt)
    }
}
