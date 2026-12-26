package ru.wishka.memory.ui.theme

import androidx.compose.material3.Typography
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.em
import androidx.compose.ui.unit.sp
import ru.wishka.memory.R

/**
 * Два шрифта, как в референсах: широкий тонкий Unbounded — для заголовков
 * и слова MEMORY, спокойный Inter — для текста. Оба под лицензией OFL
 * (docs/licenses), с кириллицей.
 */
val Unbounded = FontFamily(
    Font(R.font.unbounded_extralight, FontWeight.ExtraLight),
    Font(R.font.unbounded_regular, FontWeight.Normal),
)

val Inter = FontFamily(
    Font(R.font.inter_light, FontWeight.Light),
    Font(R.font.inter_regular, FontWeight.Normal),
    Font(R.font.inter_medium, FontWeight.Medium),
    Font(R.font.inter_semibold, FontWeight.SemiBold),
)

// Все стили — на наших шрифтах: стили, что не заданы ниже явно, раньше
// брали шрифт системы (Roboto), и подписи выглядели «из другого приложения».
private val Base = Typography()

val MemoryTypography = Typography(
    displayLarge = Base.displayLarge.copy(fontFamily = Unbounded, fontWeight = FontWeight.ExtraLight),
    displayMedium = Base.displayMedium.copy(fontFamily = Unbounded, fontWeight = FontWeight.ExtraLight),
    headlineLarge = Base.headlineLarge.copy(fontFamily = Unbounded, fontWeight = FontWeight.ExtraLight),
    headlineMedium = Base.headlineMedium.copy(fontFamily = Unbounded, fontWeight = FontWeight.ExtraLight),
    titleLarge = TextStyle(
        fontFamily = Inter, fontWeight = FontWeight.SemiBold,
        fontSize = 20.sp, lineHeight = 26.sp,
    ),
    titleSmall = TextStyle(
        fontFamily = Inter, fontWeight = FontWeight.SemiBold,
        fontSize = 14.sp, lineHeight = 20.sp,
    ),
    bodySmall = TextStyle(
        fontFamily = Inter, fontWeight = FontWeight.Normal,
        fontSize = 13.sp, lineHeight = 18.sp,
    ),
    labelMedium = TextStyle(
        fontFamily = Inter, fontWeight = FontWeight.Medium,
        fontSize = 12.sp, lineHeight = 16.sp, letterSpacing = 0.02.em,
    ),
    // Заголовок экрана: «ЛЕНТА», «ЧАТЫ», «ПРОФИЛЬ»
    displaySmall = TextStyle(
        fontFamily = Unbounded, fontWeight = FontWeight.ExtraLight,
        fontSize = 30.sp, lineHeight = 36.sp, letterSpacing = 0.06.em,
    ),
    headlineSmall = TextStyle(
        fontFamily = Unbounded, fontWeight = FontWeight.ExtraLight,
        fontSize = 22.sp, lineHeight = 28.sp, letterSpacing = 0.04.em,
    ),
    titleMedium = TextStyle(
        fontFamily = Inter, fontWeight = FontWeight.SemiBold,
        fontSize = 16.sp, lineHeight = 22.sp,
    ),
    bodyLarge = TextStyle(
        fontFamily = Inter, fontWeight = FontWeight.Normal,
        fontSize = 16.sp, lineHeight = 23.sp,
    ),
    bodyMedium = TextStyle(
        fontFamily = Inter, fontWeight = FontWeight.Normal,
        fontSize = 14.sp, lineHeight = 20.sp,
    ),
    labelLarge = TextStyle(
        fontFamily = Inter, fontWeight = FontWeight.Medium,
        fontSize = 14.sp, letterSpacing = 0.02.em,
    ),
    // Заголовки разделов и мелкие метки — капслоком с лёгкой разрядкой
    // (11 sp: 10 на пёстром фоне читалось с трудом, широкая разрядка рябила)
    labelSmall = TextStyle(
        fontFamily = Inter, fontWeight = FontWeight.Medium,
        fontSize = 11.sp, lineHeight = 14.sp, letterSpacing = 0.08.em,
    ),
)
