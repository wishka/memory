package ru.wishka.memory.ui.components

import androidx.compose.animation.core.MutableTransitionState
import androidx.compose.animation.fadeIn
import androidx.compose.animation.scaleIn
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ProvideTextStyle
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import ru.wishka.memory.ui.theme.Palette

/**
 * Окно-вопрос в стиле Memory: стеклянная карточка со скруглением 28,
 * заголовок, текст и кнопки справа. Мягко появляется (чуть растёт из
 * 94 % и проявляется). Тот же набор параметров, что у AlertDialog из
 * Material, — стандартное окно выглядело чужим рядом со стеклом и
 * градиентами, поэтому все окна приложения идут через это.
 */
@Composable
fun MemoryAlertDialog(
    onDismissRequest: () -> Unit,
    confirmButton: @Composable () -> Unit,
    modifier: Modifier = Modifier,
    dismissButton: (@Composable () -> Unit)? = null,
    title: (@Composable () -> Unit)? = null,
    text: (@Composable () -> Unit)? = null,
    containerColor: Color = Palette.Night,
) {
    Dialog(onDismissRequest = onDismissRequest, properties = DialogProperties(usePlatformDefaultWidth = false)) {
        val shown = remember { MutableTransitionState(false).apply { targetState = true } }
        Box(Modifier.fillMaxWidth().padding(horizontal = 24.dp), contentAlignment = Alignment.Center) {
            AnimatedVisibility(
                visibleState = shown,
                enter = fadeIn() + scaleIn(initialScale = 0.94f),
            ) {
                val shape = RoundedCornerShape(28.dp)
                Column(
                    modifier
                        .widthIn(max = 420.dp)
                        .fillMaxWidth()
                        .clip(shape)
                        .background(containerColor)
                        .glass(shape, strong = true)
                        .padding(start = 24.dp, end = 16.dp, top = 22.dp, bottom = 14.dp),
                ) {
                    Column(Modifier.padding(end = 8.dp)) {
                        if (title != null) {
                            CompositionLocalProvider(LocalContentColor provides Palette.Ink) {
                                ProvideTextStyle(MaterialTheme.typography.titleMedium) { title() }
                            }
                            Spacer(Modifier.height(10.dp))
                        }
                        if (text != null) {
                            // Длинный текст (условия, пояснения) — прокручивается внутри окна
                            Box(Modifier.heightIn(max = 420.dp).verticalScroll(rememberScrollState())) {
                                CompositionLocalProvider(LocalContentColor provides Palette.Mist) {
                                    ProvideTextStyle(MaterialTheme.typography.bodyMedium) { text() }
                                }
                            }
                        }
                    }
                    Spacer(Modifier.height(14.dp))
                    Row(
                        Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(4.dp, Alignment.End),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        dismissButton?.invoke()
                        confirmButton()
                    }
                }
            }
        }
    }
}
