package ru.wishka.memory

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import ru.wishka.memory.data.CustomFeed
import ru.wishka.memory.data.Demo
import ru.wishka.memory.data.FeedChoice
import ru.wishka.memory.data.FeedRank
import ru.wishka.memory.data.Post
import ru.wishka.memory.data.PostFilter
import ru.wishka.memory.data.StateStore
import ru.wishka.memory.i18n.L10n
import ru.wishka.memory.i18n.Lang
import ru.wishka.memory.ui.AppViewModel

/** Выбор ленты: «Друзья», «Для вас», свои ленты и «Почему я это вижу». */
class FeedModesTest {
    private val now = 10_000_000_000L
    private val vera = Demo.person(2)!!
    private val alina = Demo.person(4)!!

    @Before
    fun russian() {
        L10n.choice = Lang.Ru
    }

    private fun post(id: Long, author: Int, hoursAgo: Long, text: String = "запись", likes: Int = 0, comments: Int = 0) =
        Post(id, Demo.person(author)!!, text, 0, createdAt = now - hoursAgo * 3_600_000, likes = likes, comments = comments)

    @Test
    fun choiceKeysRoundTrip() {
        assertEquals(FeedChoice.ForYou, FeedChoice.of("foryou"))
        assertEquals(FeedChoice.Custom(7), FeedChoice.of("custom:7"))
        assertEquals(FeedChoice.Friends, FeedChoice.of("custom:x"))
        assertEquals(FeedChoice.Friends, FeedChoice.of(""))
    }

    @Test
    fun forYouRanksCloseAndDiscussedHigher() {
        val quiet = post(1, alina.id, 1)
        val discussed = post(2, alina.id, 3, likes = 40, comments = 12)
        val close = post(3, vera.id, 2)
        val stale = post(4, vera.id, 24 * 7)
        val ranked = FeedRank.forYou(listOf(quiet, discussed, close, stale), emptyList(), setOf(vera.id, alina.id), mapOf(vera.id to 1f), now)
        assertEquals(4L, ranked.last().id)
        assertTrue(ranked.indexOf(discussed) < ranked.indexOf(quiet))
        assertTrue(ranked.indexOf(close) < ranked.indexOf(quiet))
        // Друг выше незнакомого при прочих равных
        val stranger = post(5, 5, 1)
        val mixed = FeedRank.forYou(listOf(quiet), listOf(stranger), setOf(alina.id), emptyMap(), now)
        assertEquals(listOf(1L, 5L), mixed.map { it.id })
    }

    @Test
    fun customFeedRules() {
        assertEquals(setOf("горы", "море", "кофе"), FeedRank.parseTags("#Горы, море  #кофе"))
        val hike = post(1, vera.id, 1, text = "Утро на вершине #горы")
        val sea = post(2, alina.id, 1, text = "#море")
        val feed = CustomFeed(1, "Горы", tags = setOf("горы"))
        assertTrue(feed.matches(hike))
        assertFalse(feed.matches(sea))
        assertFalse(FeedRank.hasTag(post(3, 2, 1, text = "#горыч"), "горы"))
        // Люди И тип записей: Вера, только текст
        val veraText = CustomFeed(2, "Вера", people = setOf(vera.id), kinds = setOf(PostFilter.TextOnly))
        assertEquals(listOf(1L), FeedRank.custom(listOf(hike, sea), emptyList(), veraText).map { it.id })

        val why = FeedRank.why(hike, FeedChoice.Custom(2), Demo.me.id, setOf(vera.id), emptyMap(), veraText, 0, now)
        assertEquals("Подходит под ленту «Вера»", why.first())
        assertTrue(why.any { it.contains("в списке людей") })
        assertTrue(why.any { it == "Тип записи: Только текст" })
    }

    @Test
    fun whyExplainsForYou() {
        val p = post(1, vera.id, 2, likes = 9, comments = 4)
        val why = FeedRank.why(p, FeedChoice.ForYou, Demo.me.id, setOf(vera.id), mapOf(vera.id to 0.9f), null, 0, now)
        assertTrue(why.contains("Вы подписаны на ${vera.name}"))
        assertTrue(why.any { it.contains("самых близких") })
        assertTrue(why.contains("Многим понравилось: 9"))
        assertTrue(why.contains("Свежая запись"))
        val stranger = FeedRank.why(post(2, 5, 30), FeedChoice.ForYou, Demo.me.id, setOf(vera.id), emptyMap(), null, 0, now)
        assertEquals(listOf("Популярно у других людей на сервере"), stranger)
        assertEquals(listOf("Это ваша запись"), FeedRank.why(post(3, Demo.me.id, 1), FeedChoice.Friends, Demo.me.id, emptySet(), emptyMap(), null, 0, now))
    }

    @Test
    fun customFeedsAreSavedAndChosen() {
        val vm = AppViewModel(demoReplies = false)
        assertEquals("Назовите ленту", vm.saveCustomFeed(CustomFeed(0, "  ", tags = setOf("горы"))))
        assertEquals("Выберите хотя бы одно правило: людей, тип записей или тег", vm.saveCustomFeed(CustomFeed(0, "Пусто")))
        assertNull(vm.saveCustomFeed(CustomFeed(0, "Горы", people = setOf(vera.id), tags = setOf("горы"))))
        val f = vm.state.value.customFeeds.single()
        assertEquals(FeedChoice.Custom(f.id).key, vm.state.value.feedChoice)
        // Переживает сохранение
        val codec = StateStore.Codec(Demo.me)
        val back = codec.snapshot(JSONObject(codec.json(vm.snapshot()).toString()))
        assertEquals(vm.state.value.customFeeds, back.customFeeds)
        assertEquals(vm.state.value.feedChoice, back.feedChoice)
        // Удалили открытую — снова «Друзья»
        vm.deleteCustomFeed(f.id)
        assertEquals(FeedChoice.Friends.key, vm.state.value.feedChoice)
        vm.chooseFeed(FeedChoice.Custom(12345))
        assertEquals(FeedChoice.Friends.key, vm.state.value.feedChoice)
        vm.showWhy(1)
        assertEquals(1L, vm.state.value.whyPostId)
        vm.closeWhy()
        assertNull(vm.state.value.whyPostId)
    }
}
