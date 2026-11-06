package ru.wishka.memory

import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import ru.wishka.memory.data.Guide
import ru.wishka.memory.data.LegalDoc
import ru.wishka.memory.data.NotifySound
import ru.wishka.memory.data.SoundStyle
import ru.wishka.memory.data.plural
import ru.wishka.memory.data.sizeTitle
import ru.wishka.memory.i18n.EN
import ru.wishka.memory.i18n.JA
import ru.wishka.memory.i18n.KO
import ru.wishka.memory.i18n.L10n
import ru.wishka.memory.i18n.Lang
import ru.wishka.memory.i18n.t
import ru.wishka.memory.i18n.tf
import ru.wishka.memory.ui.components.compact
import java.io.File

/** Раунд 31: корейский и японский — интерфейс, гид, звуки, документы. */
class Round31Test {
    @Before
    fun russian() {
        L10n.choice = Lang.Ru
        L10n.systemLanguage = "ru"
    }

    @After
    fun reset() = russian()

    private val hangul = Regex("[\\uAC00-\\uD7A3]")
    private val kana = Regex("[\\u3040-\\u30FF\\u4E00-\\u9FFF]")
    private val placeholder = Regex("%(?:\\.\\d+)?[sdf]")

    private fun checkDictionary(name: String, dict: Map<String, String>, letters: Regex) {
        val missing = EN.keys.filter { it !in dict }
        assertTrue("$name: нет перевода: ${missing.take(5)}", missing.isEmpty())
        dict.forEach { (ru, tr) ->
            // Подстановки — в том же порядке: tf() ставит их по очереди
            assertEquals("$name: $ru", placeholder.findAll(ru).map { it.value }.toList(), placeholder.findAll(tr).map { it.value }.toList())
            assertEquals("$name: $ru", ru.count { it == '\n' }, tr.count { it == '\n' })
            assertFalse("$name: $ru", tr.isBlank())
        }
        assertTrue(name, dict.values.count { letters.containsMatchIn(it) } > dict.size * 0.9)
    }

    @Test
    fun koreanAndJapaneseCoverWholeInterface() {
        checkDictionary("ko", KO, hangul)
        checkDictionary("ja", JA, kana)
    }

    @Test
    fun languageChoiceAndFallback() {
        L10n.choice = Lang.Ko
        assertTrue(L10n.korean && L10n.eastAsian)
        assertEquals(KO["Лента"], t("Лента"))
        assertTrue(hangul.containsMatchIn(tf("Прочитано %s из %s", 3, 10)))
        // Нет корейской строки — английская, а не русская
        assertEquals("Story", EN["История§story"])
        L10n.choice = Lang.Ja
        assertEquals(JA["Лента"], t("Лента"))
        assertEquals("한국어", Lang.Ko.title)
        assertEquals("日本語", Lang.Ja.title)
        L10n.choice = Lang.System
        L10n.systemLanguage = "ko"
        assertEquals(Lang.Ko, L10n.lang)
        L10n.systemLanguage = "ja"
        assertEquals(Lang.Ja, L10n.lang)
        L10n.systemLanguage = "zh"
        assertEquals(Lang.En, L10n.lang)
    }

    @Test
    fun contextKeys() {
        // «История» — предмет в интересах; «История§story» — сторис
        assertEquals("История", t("История§story"))
        L10n.choice = Lang.En
        assertEquals("Story", t("История§story"))
        assertEquals("History", t("История"))
        L10n.choice = Lang.Ja
        assertEquals("ストーリー", t("История§story"))
    }

    @Test
    fun numbersUnitsAndPlurals() {
        L10n.choice = Lang.Ko
        assertEquals("1.2만", compact(12_345))
        assertEquals("12만", compact(123_456))
        assertEquals("1,284", compact(1_284))
        assertTrue(sizeTitle(5L * 1024 * 1024).endsWith("MB"))
        assertEquals("5 " + KO["запись"], plural(5, "запись", "записи", "записей"))
        L10n.choice = Lang.Ja
        assertEquals("120万", compact(1_200_000))
        assertTrue(L10n.locale.language == "ja")
    }

    @Test
    fun guideAndSounds() {
        for ((lang, letters) in listOf(Lang.Ko to hangul, Lang.Ja to kana)) {
            L10n.choice = lang
            Guide.chapters.forEach { c ->
                assertTrue(c.id, c.title.en == c.title.text || letters.containsMatchIn(c.title.text))
                c.topics.forEach { t -> t.steps.forEach { assertTrue(c.key(t), letters.containsMatchIn(it.text)) } }
            }
            NotifySound.entries.forEach { assertTrue(it.id, letters.containsMatchIn(it.title)) }
            SoundStyle.entries.forEach { assertTrue(it.id, it.title.any { ch -> ch.isDigit() } || letters.containsMatchIn(it.title)) }
        }
        L10n.choice = Lang.Ru
        assertTrue(Guide.search("피드").isNotEmpty())
    }

    @Test
    fun legalDocsInKoreanAndJapanese() {
        val dir = listOf(File("../docs/legal"), File("docs/legal"), File("mem/proj/docs/legal")).firstOrNull { it.isDirectory } ?: return
        LegalDoc.entries.forEach { doc ->
            assertEquals("${doc.id}.ko.md", doc.fileFor(Lang.Ko))
            assertTrue(doc.id, hangul.containsMatchIn(File(dir, doc.fileFor(Lang.Ko)).readText()))
            assertTrue(doc.id, kana.containsMatchIn(File(dir, doc.fileFor(Lang.Ja)).readText()))
        }
    }

    @Test
    fun fullWidthTagsAndMentions() {
        assertEquals(listOf("東京", "猫"), ru.wishka.memory.data.Tags.hashtags("＃東京 と #猫"))
        assertEquals(emptyList<String>(), ru.wishka.memory.data.Tags.hashtags("#a"))
        assertEquals(listOf("anna"), ru.wishka.memory.data.Tags.mentions("こんにちは ＠anna"))
    }
}
