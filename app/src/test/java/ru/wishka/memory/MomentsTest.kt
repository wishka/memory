package ru.wishka.memory

import kotlinx.coroutines.runBlocking
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import ru.wishka.memory.data.ActivityKind
import ru.wishka.memory.data.Capsule
import ru.wishka.memory.data.Capsules
import ru.wishka.memory.data.Constellation
import ru.wishka.memory.data.Demo
import ru.wishka.memory.data.FeedEnd
import ru.wishka.memory.data.Post
import ru.wishka.memory.data.Series
import ru.wishka.memory.data.SeriesRef
import ru.wishka.memory.data.StateStore
import ru.wishka.memory.data.activity
import ru.wishka.memory.data.checkIn
import ru.wishka.memory.i18n.L10n
import ru.wishka.memory.i18n.Lang
import ru.wishka.memory.ui.AppViewModel

/** «Лента с концом», «Продолжение следует», «Капсулы встречи», «Созвездие». */
class MomentsTest {
    private val vera = Demo.person(2)!!
    private val alina = Demo.person(4)!!

    @Before
    fun russian() {
        L10n.choice = Lang.Ru
    }

    private fun post(id: Long, author: Int, at: Long, series: SeriesRef? = null) =
        Post(id, Demo.person(author)!!, "запись $id", 0, createdAt = at, series = series)

    @Test
    fun feedEndSplitsNewFromSeen() {
        val me = Demo.me.id
        val posts = listOf(post(5, 2, 500), post(4, me, 450), post(3, 4, 300), post(2, 2, 200))
        // Первый раз отметки нет — всё «новое», конца не показываем
        assertEquals(posts to emptyList<Post>(), FeedEnd.split(posts, 0, me))
        // Отметка 300: свежее — новое, своё — уже видели
        val (fresh, seen) = FeedEnd.split(posts, 300, me)
        assertEquals(listOf(5L), fresh.map { it.id })
        assertEquals(listOf(4L, 3L, 2L), seen.map { it.id })
        assertEquals(500L, FeedEnd.seenAt(posts, 300))
        assertEquals(900L, FeedEnd.seenAt(posts, 900))

        // В приложении: дочитали — запомнили; отметка этого запуска не двигается
        val vm = AppViewModel(demoReplies = false)
        assertEquals(0L, vm.state.value.feedMark)
        vm.publish("Свежая запись")
        vm.markFeedSeen()
        val seenAt = vm.state.value.feedSeenAt
        assertTrue(seenAt > 0)
        assertEquals(0L, vm.state.value.feedMark)
        // Следующий запуск: отметка — где остановились
        val back = AppViewModel(demoReplies = false)
        back.restore(StateStore.Codec(Demo.me).snapshot(JSONObject(StateStore.Codec(Demo.me).json(vm.snapshot()).toString())))
        assertEquals(seenAt, back.state.value.feedMark)
        assertFalse(back.state.value.feedShowSeen)
        back.showSeenFeed()
        assertTrue(back.state.value.feedShowSeen)
    }

    @Test
    fun seriesPartsAndWaitingForMore() {
        val me = Demo.me.id
        val vm = AppViewModel(demoReplies = false)
        vm.publish("Как мы строили дом", series = SeriesRef(0, "  Дом у озера ", 1))
        val first = vm.state.value.posts.first()
        assertEquals(SeriesRef(first.id, "Дом у озера", 1), first.series)
        assertEquals(listOf(SeriesRef(first.id, "Дом у озера", 1)), vm.state.value.mySeries)
        // Продолжение: номер следующий, название то же
        vm.publish("Фундамент", series = vm.state.value.mySeries.first())
        assertEquals(SeriesRef(first.id, "Дом у озера", 2), vm.state.value.posts.first().series)
        assertEquals(listOf(1, 2), Series.parts(vm.state.value.posts, first.id).map { it.series!!.part })
        // Пустое название — без серии
        assertNull(Series.start(1, "   "))

        // Чужая серия: жду продолжения — о новой части скажут один раз
        val theirs = listOf(post(10, 2, 100, SeriesRef(10, "Ночное небо", 1)))
        val known = mapOf(10L to 1)
        assertTrue(Series.fresh(theirs, me, known).first.isEmpty())
        val withNext = theirs + post(11, 2, 200, SeriesRef(10, "Ночное небо", 2))
        val (fresh, next) = Series.fresh(withNext, me, known)
        assertEquals(listOf(11L), fresh.map { it.id })
        assertEquals(2, next[10L])
        assertTrue(Series.fresh(withNext, me, next).first.isEmpty())
        // Не жду — не говорим
        assertTrue(Series.fresh(withNext, me, emptyMap()).first.isEmpty())

        // Серия переживает сохранение и уходит на сервер
        val json = StateStore.Codec(Demo.me).postJson(vm.state.value.posts.first())
        assertEquals("Дом у озера", json.getJSONObject("series").getString("title"))
        assertEquals(2, StateStore.Codec(Demo.me).postOf(json).series!!.part)
        assertTrue(vm.state.value.activity.none { it.kind == ActivityKind.SeriesPart })
    }

    @Test
    fun capsuleOpensWhenWeMeet() = runBlocking {
        val vm = AppViewModel(demoReplies = false)
        val me = vm.state.value.me.id
        // Только другу и не пустую
        assertTrue(vm.state.value.friends.any { it.id == vera.id })
        assertEquals("Напишите, что положить в капсулу", vm.sealCapsule(vera.id, "  "))
        assertNull(vm.sealCapsule(vera.id, "Спасибо, что тогда приехала"))
        val c = vm.state.value.capsules.single()
        assertTrue(c.sealed)
        assertEquals(vera.id, c.peer(me))

        // Встреча: Вера отметила меня в своём чек-ине (демо-сервер), я подтвердил — открылась
        vm.syncWitness()
        val ask = vm.state.value.witnessRequests.single()
        assertEquals(vera.id, ask.author.id)
        vm.witness(ask.id, confirm = true)
        val opened = vm.state.value.capsules.single()
        assertFalse(opened.sealed)
        assertTrue(vm.state.value.activity.any { it.kind == ActivityKind.CapsuleOpened && it.actorId == vera.id })

        // Чистые правила: только между этими двумя, лимит на запечатанные
        val list = listOf(Capsule(1, me, vera.id, 1), Capsule(2, alina.id, me, 1), Capsule(3, me, alina.id, 1, openedAt = 5))
        val (after, n) = Capsules.open(list, me, alina.id, 10)
        assertEquals(1, n)
        assertEquals(listOf(true, false, false), after.map { it.sealed })
        val full = (1..Capsules.MAX_SEALED).map { Capsule(it.toLong(), me, vera.id, 1) }
        assertFalse(Capsules.canSeal(full, me, vera.id))
        assertTrue(Capsules.canSeal(full, me, alina.id))
        assertEquals(listOf(2L), Capsules.newlyOpened(list, list.map { if (it.id == 2L) it.copy(openedAt = 9) else it }).map { it.id })

        // Переживает сохранение
        val codec = StateStore.Codec(Demo.me)
        val back = codec.snapshot(JSONObject(codec.json(vm.snapshot()).toString()))
        assertEquals(vm.state.value.capsules, back.capsules)
    }

    @Test
    fun constellationBrightensWithSharedMoments() {
        val me = Demo.me.id
        val run = activity("run")!!.checkIn("Парк", 5.0).copy(with = listOf(vera.id), witnessed = listOf(vera.id))
        val posts = listOf(Post(1, Demo.me, "", 0, createdAt = 50, checkIn = run))
        val stars = Constellation.build(me, listOf(vera, alina), posts, emptyList(), emptyList(), emptyList())
        assertEquals(listOf(vera.id, alina.id), stars.map { it.user.id })
        val v = stars[0]
        val a = stars[1]
        assertEquals(1, v.together)
        assertEquals(50L, v.lastAt)
        assertTrue(v.brightness > a.brightness)
        // Ближе к центру — тот, с кем больше общего
        assertTrue(v.x * v.x + v.y * v.y < a.x * a.x + a.y * a.y)
        assertTrue(Constellation.build(me, emptyList(), posts, emptyList(), emptyList(), emptyList()).isEmpty())
    }
}
