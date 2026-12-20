package ru.wishka.memory

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import ru.wishka.memory.data.AuthorStatsMath
import ru.wishka.memory.i18n.L10n
import ru.wishka.memory.i18n.Lang
import ru.wishka.memory.ui.AppViewModel
import ru.wishka.memory.ui.ProfileSection

/** Статистика автора: разбор ответа сервера, часы в местное время, оценка без сервера. */
class AuthorStatsTest {
    @Before
    fun russian() {
        L10n.choice = Lang.Ru
    }

    @Test
    fun hoursShiftToLocalTime() {
        val utc = List(24) { if (it == 9) 5 else if (it == 23) 2 else 0 }
        // Москва: UTC+3 — 9:00 UTC это 12:00, 23:00 UTC — 2:00 ночи
        val local = AuthorStatsMath.shiftHours(utc, 3)
        assertEquals(5, local[12])
        assertEquals(2, local[2])
        assertEquals(listOf(2, 12), AuthorStatsMath.bestHours(local))
        assertEquals(emptyList<Int>(), AuthorStatsMath.bestHours(List(24) { 0 }))
        // Запад: UTC−5
        assertEquals(5, AuthorStatsMath.shiftHours(utc, -5)[4])
    }

    @Test
    fun parsesServerAnswer() {
        val o = JSONObject().put("days", 7).put("posts", 2).put("views", 30).put("likes", 4).put("comments", 2)
            .put("followers", 10).put("newFollowers", 3)
            .put("byDay", JSONArray(List(7) { it }))
            .put("byHour", JSONArray(List(24) { if (it == 0) 7 else 0 }))
            .put("top", JSONArray().put(JSONObject().put("id", 5).put("text", "Привет").put("views", 20).put("likes", 3).put("comments", 1)))
        val st = AuthorStatsMath.parse(o, 3)
        assertEquals(30, st.views)
        assertEquals(3, st.newFollowers)
        assertEquals(7, st.byHour[3])
        assertEquals(20, st.engagement)
        assertEquals(5L, st.top.single().id)
        assertTrue(!st.estimated)
    }

    @Test
    fun demoEstimatesFromOwnPosts() {
        val vm = AppViewModel(demoReplies = false)
        vm.publish("Моя запись для статистики")
        vm.openProfileSection(ProfileSection.Stats)
        val st = vm.state.value.authorStats
        assertNotNull(st)
        st!!
        assertTrue(st.estimated)
        assertEquals(7, st.days)
        assertEquals(7, st.byDay.size)
        assertEquals(24, st.byHour.size)
        assertTrue(st.posts >= 1)
        assertEquals(st.views, st.byDay.sum())
        assertEquals(st.views, st.byHour.sum())
        assertTrue(st.top.any { it.text == "Моя запись для статистики" })
        vm.loadStats(30)
        assertEquals(30, vm.state.value.authorStats!!.byDay.size)
        // Без сервера просмотры чужих записей не копятся и ничего не ломают
        vm.state.value.posts.firstOrNull { it.author.id != vm.state.value.me.id }?.let { vm.sawPost(it.id) }
    }
}
