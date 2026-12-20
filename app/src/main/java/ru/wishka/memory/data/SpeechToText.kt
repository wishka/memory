package ru.wishka.memory.data

import android.content.Context
import android.content.Intent
import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.os.Build
import android.os.Bundle
import android.os.ParcelFileDescriptor
import android.speech.RecognitionListener
import android.speech.RecognitionSupport
import android.speech.RecognitionSupportCallback
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import androidx.annotation.RequiresApi
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import ru.wishka.memory.i18n.t
import java.io.File
import java.io.OutputStream
import java.nio.ByteOrder
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException

/**
 * Распознавание речи из файла на самом телефоне (Android 13+): звук
 * вложения раскладывается в PCM 16 кГц моно и по трубе отдаётся
 * распознаванию на устройстве (SpeechRecognizer.createOnDeviceSpeechRecognizer,
 * EXTRA_AUDIO_SOURCE). В сеть ничего не уходит. Нет языка — просим систему
 * скачать его и говорим подождать.
 */
class SpeechToText(context: Context) : SpeechEngine {
    private val app = context.applicationContext

    override val available: Boolean
        get() = Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU && SpeechRecognizer.isOnDeviceRecognitionAvailable(app)

    override suspend fun transcribe(path: String, language: String, onProgress: (Float) -> Unit): String {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU || !available) {
            throw TranscriptError(t("На этом телефоне расшифровка недоступна — нужен Android 13 и распознавание речи на устройстве"))
        }
        if (!File(path).exists()) throw TranscriptError(t("Файл ещё не скачан — откройте его и попробуйте снова"))
        return withContext(Dispatchers.Main) { run(path, language, onProgress) }
    }

    @RequiresApi(Build.VERSION_CODES.TIRAMISU)
    private fun intent(language: String) = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
        putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
        putExtra(RecognizerIntent.EXTRA_LANGUAGE, language)
        putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)
    }

    /** Есть ли язык на телефоне; нет, но можно скачать — просим скачать. */
    @RequiresApi(Build.VERSION_CODES.TIRAMISU)
    private suspend fun checkLanguage(recognizer: SpeechRecognizer, language: String) = suspendCancellableCoroutine { cont ->
        val done = AtomicBoolean(false)
        recognizer.checkRecognitionSupport(intent(language), Executors.newSingleThreadExecutor(), object : RecognitionSupportCallback {
            override fun onSupportResult(support: RecognitionSupport) {
                if (!done.compareAndSet(false, true)) return
                val base = language.substringBefore('-')
                fun List<String>.has() = any { it.equals(language, true) || it.substringBefore('-').equals(base, true) }
                when {
                    support.installedOnDeviceLanguages.has() -> cont.resume(Unit)
                    support.pendingOnDeviceLanguages.has() ->
                        cont.resumeWithException(TranscriptError(t("Язык распознавания скачивается — попробуйте через пару минут")))
                    support.supportedOnDeviceLanguages.has() -> {
                        recognizer.triggerModelDownload(intent(language))
                        cont.resumeWithException(TranscriptError(t("Скачиваем язык распознавания — попробуйте через пару минут")))
                    }
                    else -> cont.resumeWithException(TranscriptError(t("Этот язык телефон пока не распознаёт")))
                }
            }

            override fun onError(error: Int) {
                // Не умеет сказать — пробуем как есть
                if (done.compareAndSet(false, true)) cont.resume(Unit)
            }
        })
    }

    @RequiresApi(Build.VERSION_CODES.TIRAMISU)
    private suspend fun run(path: String, language: String, onProgress: (Float) -> Unit): String {
        val recognizer = SpeechRecognizer.createOnDeviceSpeechRecognizer(app)
        try {
            checkLanguage(recognizer, language)
            val pipe = ParcelFileDescriptor.createPipe()
            val segments = mutableListOf<String>()
            val stop = AtomicBoolean(false)
            return suspendCancellableCoroutine { cont ->
                val finished = AtomicBoolean(false)
                fun finish(error: TranscriptError?) {
                    if (!finished.compareAndSet(false, true)) return
                    stop.set(true)
                    runCatching { pipe[0].close() }
                    if (error != null && segments.isEmpty()) cont.resumeWithException(error) else cont.resume(Transcripts.join(segments))
                }
                recognizer.setRecognitionListener(object : RecognitionListener {
                    override fun onSegmentResults(segmentResults: Bundle) {
                        segmentResults.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()?.let { segments += it }
                    }

                    override fun onEndOfSegmentedSession() = finish(null)

                    override fun onResults(results: Bundle) {
                        results.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()?.let { segments += it }
                        finish(null)
                    }

                    override fun onError(error: Int) = finish(
                        when (error) {
                            // Речи не нашлось — это не ошибка: пустой текст
                            SpeechRecognizer.ERROR_NO_MATCH, SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> null
                            SpeechRecognizer.ERROR_LANGUAGE_NOT_SUPPORTED, SpeechRecognizer.ERROR_LANGUAGE_UNAVAILABLE ->
                                TranscriptError(t("Этот язык телефон пока не распознаёт"))
                            SpeechRecognizer.ERROR_RECOGNIZER_BUSY -> TranscriptError(t("Распознавание занято — попробуйте ещё раз"))
                            else -> TranscriptError(t("Не получилось расшифровать"))
                        },
                    )

                    override fun onReadyForSpeech(params: Bundle?) {}
                    override fun onBeginningOfSpeech() {}
                    override fun onRmsChanged(rmsdB: Float) {}
                    override fun onBufferReceived(buffer: ByteArray?) {}
                    override fun onEndOfSpeech() {}
                    override fun onPartialResults(partialResults: Bundle?) {}
                    override fun onEvent(eventType: Int, params: Bundle?) {}
                })
                recognizer.startListening(intent(language).apply {
                    putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE, pipe[0])
                    putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE_CHANNEL_COUNT, 1)
                    putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE_ENCODING, AudioFormat.ENCODING_PCM_16BIT)
                    putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE_SAMPLING_RATE, 16_000)
                    putExtra(RecognizerIntent.EXTRA_SEGMENTED_SESSION, RecognizerIntent.EXTRA_AUDIO_SOURCE)
                })
                // Звук — в трубу из отдельного потока: распознавание читает с другой стороны
                Thread({
                    val error = runCatching {
                        ParcelFileDescriptor.AutoCloseOutputStream(pipe[1]).use { out -> decode(path, out, stop, onProgress) }
                    }.exceptionOrNull()
                    if (error is TranscriptError) android.os.Handler(app.mainLooper).post { finish(error) }
                }, "memory-transcribe").start()
                cont.invokeOnCancellation {
                    stop.set(true)
                    runCatching { pipe[0].close() }
                }
            }
        } finally {
            recognizer.destroy()
        }
    }

    /** Звуковую дорожку файла — в PCM 16 кГц моно, в out; progress — доля длительности. */
    private fun decode(path: String, out: OutputStream, stop: AtomicBoolean, onProgress: (Float) -> Unit) {
        val extractor = MediaExtractor()
        extractor.setDataSource(path)
        val track = (0 until extractor.trackCount).firstOrNull { extractor.getTrackFormat(it).getString(MediaFormat.KEY_MIME)?.startsWith("audio/") == true }
            ?: run { extractor.release(); throw TranscriptError(t("В файле нет звука")) }
        extractor.selectTrack(track)
        val format = extractor.getTrackFormat(track)
        val durationUs = if (format.containsKey(MediaFormat.KEY_DURATION)) format.getLong(MediaFormat.KEY_DURATION) else 0L
        if (durationUs / 1000 > Transcripts.MAX_MS) { extractor.release(); throw TranscriptError(t("Длиннее 10 минут — такое не расшифровываем")) }
        val codec = MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME)!!)
        codec.configure(format, null, null, 0)
        codec.start()
        var resampler: Resampler? = null
        val info = MediaCodec.BufferInfo()
        var inputDone = false
        try {
            while (!stop.get()) {
                if (!inputDone) {
                    val i = codec.dequeueInputBuffer(10_000)
                    if (i >= 0) {
                        val buf = codec.getInputBuffer(i)!!
                        val n = extractor.readSampleData(buf, 0)
                        if (n < 0) {
                            codec.queueInputBuffer(i, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                            inputDone = true
                        } else {
                            codec.queueInputBuffer(i, 0, n, extractor.sampleTime, 0)
                            if (durationUs > 0) onProgress((extractor.sampleTime.toFloat() / durationUs).coerceIn(0f, 1f))
                            extractor.advance()
                        }
                    }
                }
                val o = codec.dequeueOutputBuffer(info, 10_000)
                if (o == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    val f = codec.outputFormat
                    resampler = Resampler(f.getInteger(MediaFormat.KEY_SAMPLE_RATE), f.getInteger(MediaFormat.KEY_CHANNEL_COUNT))
                } else if (o >= 0) {
                    val buf = codec.getOutputBuffer(o)!!
                    if (info.size > 0) {
                        val r = resampler ?: Resampler(
                            format.getInteger(MediaFormat.KEY_SAMPLE_RATE), format.getInteger(MediaFormat.KEY_CHANNEL_COUNT),
                        ).also { resampler = it }
                        buf.position(info.offset).limit(info.offset + info.size)
                        val shorts = ShortArray(info.size / 2)
                        buf.order(ByteOrder.LITTLE_ENDIAN).asShortBuffer().get(shorts)
                        val pcm = r.feed(shorts)
                        val bytes = ByteArray(pcm.size * 2)
                        for (k in pcm.indices) {
                            bytes[2 * k] = (pcm[k].toInt() and 0xFF).toByte()
                            bytes[2 * k + 1] = (pcm[k].toInt() shr 8 and 0xFF).toByte()
                        }
                        runCatching { out.write(bytes) }.onFailure { stop.set(true) }
                    }
                    codec.releaseOutputBuffer(o, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) break
                }
            }
            onProgress(1f)
        } finally {
            runCatching { codec.stop() }
            codec.release()
            extractor.release()
        }
    }
}
