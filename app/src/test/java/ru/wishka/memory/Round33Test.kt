package ru.wishka.memory

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import ru.wishka.memory.ui.components.GroupMonogram
import ru.wishka.memory.ui.theme.Palette
import ru.wishka.memory.ui.theme.PaletteColors
import kotlin.math.pow

/**
 * Раунд 33: светлая тема «Рассветная туманность». Главные кнопки днём —
 * сочный градиент с белым текстом; ночью всё как было.
 */
class Round33Test {
    /** Относительная яркость по WCAG. */
    private fun luminance(c: androidx.compose.ui.graphics.Color): Double {
        fun ch(v: Float): Double = if (v <= 0.03928f) v / 12.92 else ((v + 0.055) / 1.055).pow(2.4)
        return 0.2126 * ch(c.red) + 0.7152 * ch(c.green) + 0.0722 * ch(c.blue)
    }

    private fun contrast(a: androidx.compose.ui.graphics.Color, b: androidx.compose.ui.graphics.Color): Double {
        val (hi, lo) = listOf(luminance(a), luminance(b)).sortedDescending()
        return (hi + 0.05) / (lo + 0.05)
    }

    private fun checkButtons(p: PaletteColors, min: Double) {
        assertTrue("начало кнопки: ${contrast(p.onAccent, p.accentA)}", contrast(p.onAccent, p.accentA) >= min)
        assertTrue("конец кнопки: ${contrast(p.onAccent, p.accentB)}", contrast(p.onAccent, p.accentB) >= min)
    }

    @Test
    fun dawnButtonsAreReadable() {
        // Днём: белый текст на градиенте — не меньше 4.5 : 1
        checkButtons(Palette.Light, 4.5)
        assertEquals(androidx.compose.ui.graphics.Color.White, Palette.Light.onAccent)
    }

    @Test
    fun nightButtonsUnchanged() {
        // Ночью кнопки — те же орхидея → океан и светлый текст, что раньше
        assertEquals(Palette.Dark.orchid, Palette.Dark.accentA)
        assertEquals(Palette.Dark.ocean, Palette.Dark.accentB)
        assertEquals(Palette.Dark.ink, Palette.Dark.onAccent)
    }

    @Test
    fun dawnTextReadsOnBackground() {
        val p = Palette.Light
        assertTrue(contrast(p.ink, p.night) >= 7.0)
        assertTrue(contrast(p.mist, p.night) >= 4.5)
    }

    @Test
    fun groupMonogram() {
        // Буква — первая буква или цифра названия, заглавная
        assertEquals("Н", GroupMonogram.letter("ночное небо"))
        assertEquals("3", GroupMonogram.letter("«3 дня в горах»"))
        assertEquals("·", GroupMonogram.letter("…"))
        // Цвета — по группе; отрицательный seed не роняет
        assertEquals(GroupMonogram.colors(1), GroupMonogram.colors(7))
        assertTrue(GroupMonogram.colors(1) != GroupMonogram.colors(2))
        GroupMonogram.colors(-5)
    }
}
