package ru.wishka.memory.ui.components

import android.graphics.Bitmap
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.gestures.detectTransformGestures
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.ColorMatrix
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import ru.wishka.memory.data.MediaFiles
import ru.wishka.memory.data.PhotoTune
import ru.wishka.memory.data.PhotoTunes
import ru.wishka.memory.data.VideoFilter
import ru.wishka.memory.i18n.t
import ru.wishka.memory.ui.theme.Palette
import java.io.File

/**
 * Правка фото во весь экран: кадр нужной формы (сдвиг пальцем, щипок —
 * увеличить), поворот, фильтры и ползунки цвета. «Готово» сохраняет новый
 * JPEG рядом с исходным и отдаёт его путь; «Отмена» — null. Исходный файл
 * не трогаем — его судьбу решает тот, кто открыл редактор.
 */
@Composable
fun PhotoTuneEditor(
    sourcePath: String,
    /** Форма кадра: ширина / высота (заставка группы — 16:9). */
    aspect: Float,
    title: String,
    onDone: (String?) -> Unit,
    maxWidth: Int = 1920,
) {
    val scope = rememberCoroutineScope()
    var tune by remember { mutableStateOf(PhotoTune()) }
    var tab by remember { mutableStateOf(0) }
    var saving by remember { mutableStateOf(false) }
    val source by produceState<Bitmap?>(null, sourcePath) {
        value = withContext(Dispatchers.IO) { MediaFiles.decodeUpright(sourcePath, 2048) }
    }
    val turned by produceState<Bitmap?>(null, source, tune.rotation) {
        value = source?.let { s -> withContext(Dispatchers.Default) { PhotoTunes.rotated(s, tune.rotation) } }
    }
    val image = remember(turned) { turned?.asImageBitmap() }
    val colors = remember(tune.filter, tune.bright, tune.contrast, tune.saturation, tune.warmth) {
        ColorFilter.colorMatrix(ColorMatrix(PhotoTunes.androidMatrix(PhotoTunes.matrix(tune))))
    }

    Dialog(onDismissRequest = { onDone(null) }, properties = DialogProperties(usePlatformDefaultWidth = false, decorFitsSystemWindows = false)) {
        Column(Modifier.fillMaxSize().background(Palette.Void).statusBarsPadding().navigationBarsPadding()) {
            Row(Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                GhostButton(t("Отмена"), onClick = { onDone(null) })
                Text(title, style = MaterialTheme.typography.titleMedium, color = Palette.Ink, modifier = Modifier.weight(1f).padding(horizontal = 12.dp), maxLines = 1)
                GlowButton(t("Готово"), enabled = source != null && !saving, onClick = {
                    val src = source ?: return@GlowButton
                    saving = true
                    scope.launch {
                        val path = withContext(Dispatchers.IO) {
                            runCatching {
                                val out = PhotoTunes.render(src, tune, aspect, maxWidth)
                                val file = File(File(sourcePath).parentFile, "tuned-${java.util.UUID.randomUUID()}.jpg")
                                file.outputStream().use { out.compress(Bitmap.CompressFormat.JPEG, 90, it) }
                                file.absolutePath
                            }.getOrNull()
                        }
                        saving = false
                        onDone(path)
                    }
                })
            }
            // Кадр: фото под ним двигается и увеличивается
            Box(Modifier.weight(1f).fillMaxWidth().padding(16.dp), contentAlignment = Alignment.Center) {
                val img = image
                val tb = turned
                Box(
                    Modifier
                        .fillMaxWidth()
                        .aspectRatio(aspect)
                        .clip(RoundedCornerShape(16.dp))
                        .border(1.dp, Palette.Lilac, RoundedCornerShape(16.dp))
                        .background(Palette.Night)
                        .semantics { contentDescription = t("Кадр: двигайте фото пальцем, двумя пальцами — увеличить") },
                ) {
                    if (img != null && tb != null) {
                        Canvas(
                            Modifier
                                .fillMaxSize()
                                .pointerInput(tb.width, tb.height, aspect) {
                                    detectTransformGestures { centroid, pan, zoom, _ ->
                                        val w = size.width.toFloat()
                                        val h = size.height.toFloat()
                                        tune = PhotoTunes.gesture(
                                            tb.width, tb.height, aspect, tune,
                                            pan.x / w, pan.y / w, zoom,
                                            (centroid.x - w / 2) / w, (centroid.y - h / 2) / w,
                                        )
                                    }
                                },
                        ) {
                            // Та же геометрия, что у готового фото: кусок, что войдёт в кадр, — во весь кадр
                            val box = PhotoTunes.crop(tb.width, tb.height, aspect, tune)
                            val k = size.width / box.width
                            drawImage(
                                img,
                                srcOffset = IntOffset.Zero,
                                srcSize = IntSize(tb.width, tb.height),
                                dstOffset = IntOffset((-box.left * k).toInt(), (-box.top * k).toInt()),
                                dstSize = IntSize((tb.width * k).toInt(), (tb.height * k).toInt()),
                                colorFilter = colors,
                            )
                        }
                    }
                }
            }
            Row(Modifier.padding(horizontal = 16.dp), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                listOf(t("Кадр"), t("Фильтры"), t("Цвет")).forEachIndexed { i, name -> Chip(name, active = tab == i) { tab = i } }
            }
            Column(
                Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).padding(16.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp),
            ) {
                when (tab) {
                    0 -> Row(horizontalArrangement = Arrangement.spacedBy(10.dp), verticalAlignment = Alignment.CenterVertically) {
                        GhostButton("⟳ " + t("Повернуть"), onClick = { tune = PhotoTunes.rotate(tune) })
                        GhostButton(t("Сбросить"), onClick = { tune = PhotoTune() })
                        Spacer(Modifier.width(4.dp))
                        Text(t("Двигайте фото пальцем, двумя пальцами — увеличить"), style = MaterialTheme.typography.bodySmall, color = Palette.Mist)
                    }
                    1 -> Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        VideoFilter.entries.forEach { f -> Chip(t(f.title), active = tune.filter == f) { tune = tune.copy(filter = f) } }
                    }
                    else -> {
                        TuneSlider(t("Яркость"), tune.bright) { tune = tune.copy(bright = it) }
                        TuneSlider(t("Контраст"), tune.contrast) { tune = tune.copy(contrast = it) }
                        TuneSlider(t("Насыщенность"), tune.saturation) { tune = tune.copy(saturation = it) }
                        TuneSlider(t("Тепло"), tune.warmth) { tune = tune.copy(warmth = it) }
                    }
                }
            }
        }
    }
}

@Composable
private fun TuneSlider(title: String, value: Float, onChange: (Float) -> Unit) {
    Column {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(title, style = MaterialTheme.typography.labelLarge, color = Palette.Ink, modifier = Modifier.weight(1f))
            Text(((value * 100).toInt()).let { if (it > 0) "+$it" else "$it" }, style = MaterialTheme.typography.labelMedium, color = Palette.Mist)
        }
        Slider(
            value = value, onValueChange = onChange, valueRange = -1f..1f,
            colors = SliderDefaults.colors(thumbColor = Palette.Lilac, activeTrackColor = Palette.Lilac, inactiveTrackColor = Palette.Mist.copy(alpha = 0.3f)),
        )
    }
}
