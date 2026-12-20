package ru.wishka.memory

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import ru.wishka.memory.data.Attachment
import ru.wishka.memory.data.Demo
import ru.wishka.memory.data.MediaKind
import ru.wishka.memory.data.Resampler
import ru.wishka.memory.data.SpeechEngine
import ru.wishka.memory.data.StateStore
import ru.wishka.memory.data.TranscriptState
import ru.wishka.memory.data.Transcripts
import ru.wishka.memory.i18n.L10n
import ru.wishka.memory.i18n.Lang
import ru.wishka.memory.ui.AppViewModel

/** Расшифровка голосовых и видео: звук для распознавания, сборка текста, что и когда расшифровываем. */
class TranscriptsTest {
    @Before
    fun russian() {
        L10n.choice = Lang.Ru
    }

    private val voice = Attachment("v1", MediaKind.Document, "/data/voice.m4a", voice = true, durationMs = 5_000)

    @Test
    fun resamplesToMono16k() {
        // 48 кГц стерео, секунда: левый канал 1000, правый 3000 → моно 2000, 16 000 отсчётов
        val r = Resampler(48_000, 2)
        val second = ShortArray(48_000 * 2) { if (it % 2 == 0) 1000 else 3000 }
        // Подаём кусками разной длины — на стыках ничего не теряется
        var out = 0
        var values = mutableSetOf<Short>()
        var from = 0
        for (size in listOf(9_600, 30_002, 56_398)) {
            val piece = second.copyOfRange(from, from + size)
            from += size
            val pcm = r.feed(piece)
            out += pcm.size
            values += pcm.toSet()
        }
        assertTrue("$out", out in 15_998..16_000)
        assertEquals(setOf<Short>(2000), values)
        // 8 кГц моно → 16 кГц: вдвое больше, середина — между соседями
        val up = Resampler(8_000, 1).feed(shortArrayOf(0, 100, 200, 300))
        assertEquals(listOf<Short>(0, 50, 100, 150, 200, 250), up.toList())
        assertEquals(0, Resampler(16_000, 2).feed(ShortArray(1)).size)
    }

    @Test
    fun joinsSegmentsIntoText() {
        assertEquals("Привет как дела Завтра в семь", Transcripts.join(listOf(" привет  как дела", "", "завтра в   семь ")))
        assertEquals("", Transcripts.join(listOf(" ", "")))
        assertEquals("Речи не слышно", Transcripts.shown(""))
    }

    @Test
    fun voiceAndVideoOnly() {
        assertTrue(Transcripts.eligible(voice))
        assertTrue(Transcripts.eligible(Attachment("x", MediaKind.Video, "/a.mp4")))
        assertFalse(Transcripts.eligible(Attachment("x", MediaKind.Photo, "/a.jpg")))
        assertFalse(Transcripts.eligible(Attachment("x", MediaKind.Document, "/a.pdf")))
        assertTrue(Transcripts.tooLong(voice.copy(durationMs = 11 * 60_000L)))
        assertEquals("/a.mp4", Transcripts.key(Attachment("", MediaKind.Video, "/a.mp4")))
    }

    @Test
    fun saysWhyItCannot() {
        val vm = AppViewModel(demoReplies = false)
        // Без распознавания на телефоне — сразу понятная причина
        vm.transcribe(voice)
        assertTrue(vm.transcriptOf(voice) is TranscriptState.Failed)
        // Есть, но запись длиннее 10 минут
        vm.attachSpeech(object : SpeechEngine {
            override val available = true
            override suspend fun transcribe(path: String, language: String, onProgress: (Float) -> Unit) = "не должно звать"
        })
        assertTrue(vm.canTranscribe)
        val long = voice.copy(id = "v2", durationMs = 20 * 60_000L)
        vm.transcribe(long)
        val failed = vm.transcriptOf(long) as TranscriptState.Failed
        assertTrue(failed.reason.contains("10 минут"))
        // Ещё не скачанный файл с сервера
        val remote = voice.copy(id = "v3", path = "/v1/uploads/abc")
        vm.transcribe(remote)
        assertTrue(vm.transcriptOf(remote) is TranscriptState.Failed)
        assertNull(vm.transcriptOf(voice.copy(id = "other")))
    }

    @Test
    fun readyTextIsKept() {
        val vm = AppViewModel(demoReplies = false)
        val codec = StateStore.Codec(Demo.me)
        val snap = vm.snapshot().copy(transcripts = mapOf("v1" to "Буду через пять минут"))
        val back = codec.snapshot(JSONObject(codec.json(snap).toString()))
        assertEquals(mapOf("v1" to "Буду через пять минут"), back.transcripts)
        vm.restore(back)
        assertEquals(TranscriptState.Done("Буду через пять минут"), vm.transcriptOf(voice))
    }
}
