package ru.wishka.memory

import kotlinx.coroutines.runBlocking
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import ru.wishka.memory.data.ActivityKind
import ru.wishka.memory.data.Demo
import ru.wishka.memory.data.Recap
import ru.wishka.memory.data.RecapPeriod
import ru.wishka.memory.data.StateStore
import ru.wishka.memory.data.WitnessedCheckIn
import ru.wishka.memory.data.activity
import ru.wishka.memory.data.asWitness
import ru.wishka.memory.data.checkIn
import ru.wishka.memory.data.waitsFor
import ru.wishka.memory.i18n.L10n
import ru.wishka.memory.i18n.Lang
import ru.wishka.memory.ui.AppViewModel

/** Чек-ин со свидетелем: отметить друзей «вместе с», подтвердить — засчитано и вам. */
class WitnessTest {
    @Before
    fun russian() {
        L10n.choice = Lang.Ru
    }

    @Test
    fun companionsAreOnlyFriendsAndConfirmationIsNotTrusted() {
        val vm = AppViewModel(demoReplies = false)
        val friend = vm.state.value.following.first()
        val stranger = 987_654
        val run = activity("run")!!.checkIn("Парк", 5.0).copy(with = listOf(friend, stranger, vm.state.value.me.id), witnessed = listOf(friend))
        vm.publish("", checkIn = run)
        val c = vm.state.value.posts.first().checkIn!!
        assertEquals(listOf(friend), c.with)
        assertTrue(c.witnessed.isEmpty())
        assertTrue(c.waitsFor(friend))
    }

    @Test
    fun confirmCountsForWitness() = runBlocking {
        val vm = AppViewModel(demoReplies = false)
        vm.joinGoal("km")
        fun km() = vm.state.value.together.goals.first { it.id == "km" }
        val goalBefore = km()
        vm.syncWitness()
        val ask = vm.state.value.witnessRequests.single()
        assertEquals(Demo.people.first().id, ask.author.id)
        assertTrue(vm.state.value.activity.any { it.kind == ActivityKind.Witness && it.targetId == ask.id })
        val kmBefore = vm.state.value.movedKm

        vm.witness(ask.id, confirm = true)
        val s = vm.state.value
        assertTrue(s.witnessRequests.isEmpty())
        assertEquals(kmBefore + 6.0, s.movedKm, 0.001)
        assertEquals(ask.id, s.witnessed.single().postId)
        // 6 км — и в общую цель
        assertEquals(goalBefore.total + 6.0, km().total, 0.001)
        assertEquals(goalBefore.mine + 6.0, km().mine, 0.001)
        // Повтор не засчитывает дважды
        vm.witness(ask.id, confirm = true)
        assertEquals(1, vm.state.value.witnessed.size)

        // Передумали — «Не со мной»: снято
        vm.witness(ask.id, confirm = false)
        assertTrue(vm.state.value.witnessed.isEmpty())
        assertEquals(kmBefore, vm.state.value.movedKm, 0.001)
        // …и из общей цели — ровно столько же, участие остаётся
        assertEquals(goalBefore.total, km().total, 0.001)
        assertEquals(goalBefore.mine, km().mine, 0.001)
        assertTrue(km().joined)
    }

    @Test
    fun witnessSeesActivityButNotAuthorsRating() {
        val movie = activity("movie")!!.checkIn("Дюна", 0.0, rating = 5).copy(with = listOf(7), witnessed = listOf(7))
        val w = movie.asWitness()
        assertEquals(0, w.rating)
        assertTrue(w.with.isEmpty())
        assertEquals("Дюна", w.subject)
        // В итогах месяца — тоже
        val at = 1_800_000_000_000L
        val zone = java.time.ZoneId.of("UTC")
        val d = java.time.Instant.ofEpochMilli(at).atZone(zone)
        val recap = Recap.compute(Demo.me, emptyList(), emptyList(), RecapPeriod.Month, d.year, d.monthValue, zone, listOf(WitnessedCheckIn(1, 7, w, at)))
        assertEquals(1, recap.checkIns)
    }

    @Test
    fun companionsSurviveCodec() {
        val c = StateStore.Codec(Demo.me)
        val run = activity("run")!!.checkIn("Парк", 5.0).copy(with = listOf(3, 4), witnessed = listOf(4))
        val post = ru.wishka.memory.data.Post(1, Demo.people.first(), "", 0, createdAt = 1, checkIn = run)
        val back = c.postOf(JSONObject(c.postJson(post).toString())).checkIn!!
        assertEquals(listOf(3, 4), back.with)
        assertEquals(listOf(4), back.witnessed)
        assertFalse(back.waitsFor(4))
        assertTrue(back.waitsFor(3))
    }

    @Test
    fun withdrawTakesBackExactlyWhatWasGiven() {
        val demo = ru.wishka.memory.data.TogetherDemo.initial(0).joinGoal("km")
        val run = activity("run")!!.checkIn("Парк", 5.0)
        val shares = demo.checkInShares(run)
        assertEquals(mapOf("km" to 5.0), shares)
        val back = demo.withShares(shares).withdraw(shares)
        assertEquals(demo.goals, back.goals)
        // Ниже нуля не опускается
        assertTrue(demo.withdraw(mapOf("km" to 1e12)).goals.first { it.id == "km" }.total >= 0.0)
    }
}
