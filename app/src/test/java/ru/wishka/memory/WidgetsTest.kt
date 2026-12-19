package ru.wishka.memory

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import ru.wishka.memory.data.Demo
import ru.wishka.memory.data.Post
import ru.wishka.memory.data.WidgetData
import ru.wishka.memory.data.activity
import ru.wishka.memory.data.checkIn
import ru.wishka.memory.i18n.L10n
import ru.wishka.memory.i18n.Lang
import ru.wishka.memory.ui.AppViewModel

/** Виджеты на домашнем экране: что попадает в снимок и как он переживает JSON. */
class WidgetsTest {
    @Before
    fun russian() {
        L10n.choice = Lang.Ru
    }

    @Test
    fun friendsAreNewestFirstAndOnlyFriends() {
        val now = 1_800_000_000_000L
        val vera = Demo.people[0]
        val mark = Demo.people[1]
        val stranger = Demo.people[2]
        val posts = listOf(
            Post(1, vera, "Старое", 0, createdAt = now - 3 * 3_600_000),
            Post(2, mark, "", 0, createdAt = now - 60_000, checkIn = activity("run")!!.checkIn("Парк", 6.0)),
            Post(3, stranger, "Не друг", 0, createdAt = now),
            Post(4, Demo.me, "Моё", 0, createdAt = now),
            Post(5, vera, "Свежее", 0, createdAt = now - 120_000),
            Post(6, vera, "Самое старое", 0, createdAt = now - 9 * 3_600_000),
        )
        val vm = AppViewModel(demoReplies = false)
        val d = WidgetData.build(Demo.me.id, posts, setOf(vera.id, mark.id), vm.state.value.together, 2, now)
        assertEquals(listOf(2L, 5L, 1L), d.friends.map { it.postId })
        assertEquals("🏃", d.friends[0].emoji)
        assertTrue(d.friends[0].line, d.friends[0].line.contains("6 км"))
        assertEquals(2, d.witnessWaiting)
        assertNotNull(d.goal)
    }

    @Test
    fun survivesJson() {
        val vm = AppViewModel(demoReplies = false)
        val s = vm.state.value
        val d = WidgetData.build(s.me.id, s.feedWithOlder, s.following, s.together, 0, 1_800_000_000_000L)
        assertEquals(d, WidgetData.fromJson(org.json.JSONObject(d.toJson().toString())))
    }
}
