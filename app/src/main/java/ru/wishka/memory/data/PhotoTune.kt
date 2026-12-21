package ru.wishka.memory.data

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.ColorMatrixColorFilter
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.RectF
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * Правка фото перед тем, как поставить его (заставка группы и не только):
 * кадр нужной формы (сдвиг пальцем, щипок), поворот на 90°, фильтр и
 * ползунки яркости, контраста, насыщенности и тепла. Фильтры — те же, что
 * у видео в PRISM (VideoFilter). Всё, кроме самой картинки, — чистые
 * расчёты: их проверяют тесты.
 */
data class PhotoTune(
    /** Поворот по часовой: 0, 90, 180, 270. */
    val rotation: Int = 0,
    val filter: VideoFilter = VideoFilter.None,
    /** Ползунки −1…1. */
    val bright: Float = 0f,
    val contrast: Float = 0f,
    val saturation: Float = 0f,
    val warmth: Float = 0f,
    /** Масштаб кадра: 1 — фото закрывает кадр целиком. */
    val zoom: Float = 1f,
    /** Сдвиг середины фото от середины кадра, в ширинах кадра. */
    val panX: Float = 0f,
    val panY: Float = 0f,
) {
    val untouched: Boolean get() = this == PhotoTune()
}

/** Кусок исходного (уже повёрнутого) фото, который попадёт в кадр: в пикселях. */
data class CropBox(val left: Float, val top: Float, val width: Float, val height: Float)

object PhotoTunes {
    const val MAX_ZOOM = 5f

    fun rotate(t: PhotoTune): PhotoTune = t.copy(rotation = (t.rotation + 90) % 360, zoom = 1f, panX = 0f, panY = 0f)

    /** Размер фото после поворота. */
    fun rotatedSize(w: Int, h: Int, rotation: Int): Pair<Int, Int> = if (rotation % 180 == 0) w to h else h to w

    /**
     * Масштаб «пиксель фото → ширина кадра»: при zoom = 1 фото закрывает
     * кадр (ширина 1, высота 1 / aspect) целиком.
     */
    fun scale(w: Int, h: Int, aspect: Float, zoom: Float): Float = max(1f / w, (1f / aspect) / h) * zoom

    /** Сдвиг не даёт открыть пустоту по краям кадра. */
    fun clampPan(w: Int, h: Int, aspect: Float, t: PhotoTune): PhotoTune {
        val s = scale(w, h, aspect, t.zoom)
        val maxX = max(0f, (w * s - 1f) / 2)
        val maxY = max(0f, (h * s - 1f / aspect) / 2)
        return t.copy(panX = t.panX.coerceIn(-maxX, maxX), panY = t.panY.coerceIn(-maxY, maxY))
    }

    /**
     * Жест: сдвиг (в ширинах кадра) и щипок вокруг пальцев (cx, cy —
     * точка между пальцами от середины кадра, в ширинах кадра).
     */
    fun gesture(w: Int, h: Int, aspect: Float, t: PhotoTune, panX: Float, panY: Float, zoom: Float, cx: Float, cy: Float): PhotoTune {
        val z = (t.zoom * zoom).coerceIn(1f, MAX_ZOOM)
        val k = z / t.zoom
        val moved = t.copy(zoom = z, panX = cx + (t.panX - cx) * k + panX, panY = cy + (t.panY - cy) * k + panY)
        return clampPan(w, h, aspect, moved)
    }

    /** Что из (повёрнутого) фото войдёт в кадр. */
    fun crop(w: Int, h: Int, aspect: Float, t: PhotoTune): CropBox {
        val c = clampPan(w, h, aspect, t)
        val s = scale(w, h, aspect, c.zoom)
        val cw = (1f / s).coerceAtMost(w.toFloat())
        val ch = (1f / aspect / s).coerceAtMost(h.toFloat())
        val left = ((w * s - 1f) / 2 - c.panX) / s
        val top = ((h * s - 1f / aspect) / 2 - c.panY) / s
        // max(0, …): погрешность Float не должна дать пустой диапазон (coerceIn упал бы)
        return CropBox(left.coerceIn(0f, max(0f, w - cw)), top.coerceIn(0f, max(0f, h - ch)), cw, ch)
    }

    /** Цвет: фильтр, потом ползунки. Матрица 3 × 4, как у видео. */
    fun matrix(t: PhotoTune): FloatArray = with(ColorMatrix) {
        // then: «сначала аргумент, потом this» — фильтр, а поверх ползунки
        adjust(t.bright, t.contrast, t.saturation, t.warmth).then(t.filter.matrix)
    }

    /** Та же матрица в виде Android (4 × 5, сдвиг — в единицах 0…255). */
    fun androidMatrix(m: FloatArray): FloatArray = floatArrayOf(
        m[0], m[1], m[2], 0f, m[3] * 255f,
        m[4], m[5], m[6], 0f, m[7] * 255f,
        m[8], m[9], m[10], 0f, m[11] * 255f,
        0f, 0f, 0f, 1f, 0f,
    )

    /** Повёрнутая копия фото (для показа и для обрезки). */
    fun rotated(source: Bitmap, rotation: Int): Bitmap {
        if (rotation % 360 == 0) return source
        val m = Matrix().apply { postRotate(rotation.toFloat()) }
        return Bitmap.createBitmap(source, 0, 0, source.width, source.height, m, true)
    }

    /** Готовое фото: кадр, цвет; ширина — не больше maxWidth. */
    fun render(source: Bitmap, t: PhotoTune, aspect: Float, maxWidth: Int): Bitmap {
        val turned = rotated(source, t.rotation)
        val box = crop(turned.width, turned.height, aspect, t)
        val outW = box.width.coerceAtMost(maxWidth.toFloat()).roundToInt().coerceAtLeast(1)
        val outH = (outW / aspect).roundToInt().coerceAtLeast(1)
        val out = Bitmap.createBitmap(outW, outH, Bitmap.Config.ARGB_8888)
        val paint = Paint(Paint.FILTER_BITMAP_FLAG or Paint.ANTI_ALIAS_FLAG).apply {
            colorFilter = ColorMatrixColorFilter(android.graphics.ColorMatrix(androidMatrix(matrix(t))))
        }
        val src = android.graphics.Rect(box.left.roundToInt(), box.top.roundToInt(), (box.left + box.width).roundToInt(), (box.top + box.height).roundToInt())
        Canvas(out).drawBitmap(turned, src, RectF(0f, 0f, outW.toFloat(), outH.toFloat()), paint)
        return out
    }
}

/**
 * Форма рамки фото в записи: по самому снимку, но не уже 4:5 и не шире
 * 1.91:1 (как в Instagram). Снимок другой формы входит в рамку целиком —
 * без обрезки. Пока размер неизвестен — квадрат.
 */
object MediaShape {
    const val TALLEST = 0.8f
    const val WIDEST = 1.91f

    fun frame(width: Int, height: Int): Float =
        if (width <= 0 || height <= 0) 1f else (width.toFloat() / height).coerceIn(TALLEST, WIDEST)
}
