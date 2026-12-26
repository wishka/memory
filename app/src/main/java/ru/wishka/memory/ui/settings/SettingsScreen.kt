package ru.wishka.memory.ui.settings

import androidx.compose.material3.LinearProgressIndicator

import androidx.compose.foundation.shape.CircleShape

import androidx.compose.foundation.layout.size

import androidx.compose.runtime.LaunchedEffect
import androidx.compose.foundation.lazy.rememberLazyListState
import ru.wishka.memory.data.Guide
import ru.wishka.memory.ui.guide.guidePage
import ru.wishka.memory.ui.guide.GuideUi
import ru.wishka.memory.i18n.t
import ru.wishka.memory.i18n.tf
import androidx.compose.foundation.clickable
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.launch
import ru.wishka.memory.data.Audience
import ru.wishka.memory.data.Legal
import ru.wishka.memory.data.LegalDoc
import ru.wishka.memory.data.NotifySound
import ru.wishka.memory.data.NudgeKind
import ru.wishka.memory.data.SOUND_KINDS
import ru.wishka.memory.data.SoundPlayer
import ru.wishka.memory.data.SoundPrefs
import ru.wishka.memory.data.soundTitle
import ru.wishka.memory.push.MemoryNotifications
import ru.wishka.memory.ui.components.BackdropChooser
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.ui.platform.LocalContext
import ru.wishka.memory.data.Feedback
import ru.wishka.memory.data.InviteAction
import ru.wishka.memory.data.amountNumber
import ru.wishka.memory.data.growthStats
import ru.wishka.memory.ui.components.shareInvite
import ru.wishka.memory.data.DevicePrefs
import ru.wishka.memory.data.Notifications
import ru.wishka.memory.data.Privacy
import ru.wishka.memory.data.User
import ru.wishka.memory.i18n.L10n
import ru.wishka.memory.i18n.Lang
import ru.wishka.memory.ui.AppViewModel
import ru.wishka.memory.ui.SettingsPage
import ru.wishka.memory.ui.UiState
import ru.wishka.memory.ui.components.Avatar
import ru.wishka.memory.ui.components.Chip
import androidx.compose.ui.text.input.KeyboardType
import ru.wishka.memory.ui.components.FadeLine
import ru.wishka.memory.ui.components.GhostButton
import ru.wishka.memory.ui.components.GlassCard
import ru.wishka.memory.ui.components.GlassField
import ru.wishka.memory.ui.components.GlowButton
import ru.wishka.memory.ui.components.Glyph
import ru.wishka.memory.ui.components.LineIcon
import ru.wishka.memory.ui.components.glass
import ru.wishka.memory.ui.profile.RoundIconButton
import ru.wishka.memory.ui.profile.SettingRow
import ru.wishka.memory.ui.theme.Palette
import ru.wishka.memory.ui.components.MemoryAlertDialog

/** Что настройкам нужно от экрана входа: выход, смена пароля, удаление аккаунта. */
class AccountActions(
    val logout: () -> Unit,
    /** Ответ — текст ошибки или null. */
    val changePassword: suspend (current: String, new: String, repeat: String) -> String?,
    /** Ответ — текст ошибки или null (аккаунт удалён, выполнен выход). */
    val deleteAccount: suspend (password: String) -> String?,
    /** Коды восстановления и почта; null — недоступно (в тестах). */
    val recovery: ru.wishka.memory.ui.auth.RecoveryActions? = null,
    /** «Скачать мои данные»; null — недоступно (в тестах). */
    val data: DataActions? = null,
)

/**
 * Настройки за шестерёнкой в профиле. Список разделов и страница
 * каждого раздела — на одном экране, «назад» ведёт со страницы в список.
 */
@Composable
fun SettingsScreen(
    vm: AppViewModel,
    state: UiState,
    page: SettingsPage,
    contentPadding: PaddingValues,
    version: String,
    prefs: DevicePrefs,
    account: AccountActions,
) {
    // Гид: поиск и раскрытые темы переживают переход между главами
    var guideQuery by rememberSaveable { mutableStateOf("") }
    var guideOpen by rememberSaveable { mutableStateOf(emptyList<String>()) }
    val guide = GuideUi(
        query = guideQuery,
        onQuery = { guideQuery = it.take(60) },
        expanded = guideOpen.toSet(),
        onToggle = { key -> guideOpen = if (key in guideOpen) guideOpen - key else guideOpen + key },
    )
    // Новая страница или глава гида — с самого верха
    val list = rememberLazyListState()
    LaunchedEffect(page, state.guideChapter) { list.scrollToItem(0) }
    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        state = list,
        contentPadding = contentPadding,
        verticalArrangement = Arrangement.spacedBy(14.dp),
    ) {
        item {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 12.dp, vertical = 4.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                RoundIconButton(LineIcon.Back, Palette.Ink) { vm.settingsBack() }
                Spacer(Modifier.width(14.dp))
                Text(
                    page.title.uppercase(),
                    style = MaterialTheme.typography.headlineSmall,
                    color = Palette.Ink,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
            }
        }
        when (page) {
            SettingsPage.Main -> mainPage(vm, state, version, account)
            SettingsPage.Security -> {
                item { SecurityPage(account) }
                item { TwoFactorCard(vm, state.twoFactor) }
                item {
                    Card { NavRow(LineIcon.Lock, t("Устройства"), t("где вы вошли")) { vm.openSettings(SettingsPage.Devices); vm.loadDevices() } }
                }
            }
            SettingsPage.Devices -> item { DevicesPage(vm, state) }
            SettingsPage.HiddenWords -> item { HiddenWordsPage(vm, state) }
            SettingsPage.Privacy -> {
                item { PrivacyPage(state.privacy, vm::setPrivacy) { vm.openLegal(LegalDoc.Recommendations) } }
                item {
                    Card {
                        NavRow(LineIcon.Eye, t("Скрытые слова и фильтр"), if (state.privacy.hiddenWords.isEmpty()) "" else "${state.privacy.hiddenWords.size}") {
                            vm.openSettings(SettingsPage.HiddenWords)
                        }
                    }
                }
                // Право на доступ к своим данным: архив со всем, что хранится
                account.data?.let { d -> item { MyDataCard(d) } }
                // Отчёты о сбоях и статистика — только с согласия
                item { TelemetryCard() }
            }
            SettingsPage.Legal -> item { LegalPage(vm) }
            SettingsPage.Guide -> guidePage(vm, state, guide)
            SettingsPage.Blacklist -> blacklistPage(vm, state.blockedPeople)
            SettingsPage.Notifications -> item { NotificationsPage(vm, state) }
            SettingsPage.TextSize -> item { TextSizePage(prefs) }
            SettingsPage.Language -> item { LanguagePage(prefs) }
            SettingsPage.Theme -> item { ThemePage(prefs) }
            SettingsPage.Network -> item { NetworkPage(vm, state, prefs) }
            SettingsPage.About -> item { AboutPage(version, vm) }
            SettingsPage.Growth -> item { GrowthPage(vm, state, version) }
            SettingsPage.Sounds -> item { SoundsPage(vm, state) }
            SettingsPage.Wallpaper -> item {
                Column(Modifier.padding(horizontal = 16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    BackdropChooser(
                        state.backdrop, vm::setBackdrop,
                        // Бесплатно — четыре фона, остальные и своё фото — Memory+
                        locked = { it !in ru.wishka.memory.data.Premium.FREE_BACKDROPS && state.plan == ru.wishka.memory.data.PlanTier.Free },
                        onLocked = { vm.require(ru.wishka.memory.data.PremiumFeature.Backdrops) },
                    )
                    Text(
                        t("Фон для всех переписок. Свой фон для одной переписки — в её меню «⋯» вверху."),
                        style = MaterialTheme.typography.bodyMedium,
                        color = Palette.Mist,
                    )
                }
            }
        }
        item { Spacer(Modifier.height(8.dp)) }
    }
}

// ==================== СПИСОК РАЗДЕЛОВ ====================

private fun LazyListScope.mainPage(vm: AppViewModel, state: UiState, version: String, account: AccountActions) {
    item {
        Card {
            NavRow(
                LineIcon.Info, t("Гид по Memory"),
                tf("%s из %s", state.guideRead.size.coerceAtMost(Guide.topicCount), Guide.topicCount),
            ) { vm.openGuide() }
        }
    }
    item {
        Card {
            NavRow(LineIcon.Shield, t("Безопасность"), "") { vm.openSettings(SettingsPage.Security) }
            Divider()
            NavRow(LineIcon.Lock, t("Приватность"), "") { vm.openSettings(SettingsPage.Privacy) }
            Divider()
            NavRow(LineIcon.Block, t("Чёрный список"), if (state.blocked.isEmpty()) "" else "${state.blocked.size}") {
                vm.openSettings(SettingsPage.Blacklist)
            }
        }
    }
    item {
        Card {
            NavRow(LineIcon.Bell, t("Уведомления"), if (state.notifications.all) t("Вкл.") else t("Выкл.")) {
                vm.openSettings(SettingsPage.Notifications)
            }
            Divider()
            NavRow(LineIcon.Image, t("Фон переписок"), state.backdrop.kind.title) { vm.openSettings(SettingsPage.Wallpaper) }
            Divider()
            NavRow(LineIcon.TextSize, t("Размер текста"), textScaleTitle(L10n.textScale)) { vm.openSettings(SettingsPage.TextSize) }
            Divider()
            NavRow(LineIcon.Eye, t("Оформление"), themeTitle(ru.wishka.memory.ui.theme.ThemeState.mode)) { vm.openSettings(SettingsPage.Theme) }
            Divider()
            NavRow(LineIcon.Globe, t("Данные и сеть"), qualityTitle(state.mediaQuality)) { vm.openSettings(SettingsPage.Network) }
            Divider()
            NavRow(LineIcon.Globe, t("Язык"), L10n.choice.title) { vm.openSettings(SettingsPage.Language) }
            Divider()
            NavRow(LineIcon.Info, t("О приложении"), "Memory $version") { vm.openSettings(SettingsPage.About) }
            Divider()
            NavRow(LineIcon.Document, t("Документы"), "${Legal.MIN_AGE}+") { vm.openSettings(SettingsPage.Legal) }
        }
    }
    item {
        Card {
            NavRow(LineIcon.Gift, t("Друзья и идеи"), state.inviteCode) { vm.openSettings(SettingsPage.Growth) }
        }
    }
    item {
        var confirm by rememberSaveable { mutableStateOf(false) }
        Card {
            Box(Modifier.clickable { confirm = true }) { SettingRow(LineIcon.Exit, t("Выйти")) {} }
        }
        if (confirm) {
            MemoryAlertDialog(
                onDismissRequest = { confirm = false },
                containerColor = Palette.Night,
                title = { Text(t("Выйти из аккаунта?"), style = MaterialTheme.typography.titleMedium, color = Palette.Ink) },
                text = {
                    Text(
                        t("Записи и переписка останутся на этом телефоне — они вернутся, когда вы войдёте снова."),
                        style = MaterialTheme.typography.bodyMedium,
                        color = Palette.Mist,
                    )
                },
                confirmButton = {
                    TextButton(onClick = { confirm = false; account.logout() }) { Text(t("Выйти"), color = Palette.Lilac) }
                },
                dismissButton = {
                    TextButton(onClick = { confirm = false }) { Text(t("Отмена"), color = Palette.Mist) }
                },
            )
        }
    }
}

// ==================== БЕЗОПАСНОСТЬ ====================

@Composable
private fun SecurityPage(account: AccountActions) {
    val scope = rememberCoroutineScope()
    var current by remember { mutableStateOf("") }
    var new by remember { mutableStateOf("") }
    var repeat by remember { mutableStateOf("") }
    var busy by remember { mutableStateOf(false) }
    var message by remember { mutableStateOf<String?>(null) }
    var success by remember { mutableStateOf(false) }

    var deleting by rememberSaveable { mutableStateOf(false) }
    var deletePassword by remember { mutableStateOf("") }
    var deleteError by remember { mutableStateOf<String?>(null) }

    Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Card {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Caption(t("Смена пароля"))
                PasswordField(current, { current = it; message = null }, t("Текущий пароль"))
                PasswordField(new, { new = it; message = null }, t("Новый пароль"))
                PasswordField(repeat, { repeat = it; message = null }, t("Повторите новый пароль"))
                Text(
                    t("От 8 символов, с буквами и цифрами."),
                    style = MaterialTheme.typography.bodyMedium,
                    color = Palette.Mist,
                )
                message?.let {
                    Text(it, style = MaterialTheme.typography.bodyMedium, color = if (success) Palette.Lilac else MaterialTheme.colorScheme.error)
                }
                GlowButton(
                    t("Сменить пароль"),
                    enabled = !busy && current.isNotEmpty() && new.isNotEmpty() && repeat.isNotEmpty(),
                    onClick = {
                        busy = true
                        scope.launch {
                            val error = account.changePassword(current, new, repeat)
                            busy = false
                            success = error == null
                            message = error ?: t("Пароль изменён")
                            if (error == null) { current = ""; new = ""; repeat = "" }
                        }
                    },
                )
            }
        }
        account.recovery?.let { r -> Card { ru.wishka.memory.ui.auth.RecoverySettings(r) { Caption(it) } } }
        Card {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Caption(t("Как защищён аккаунт"))
                Bullet(t("Пароль не хранится — только его отпечаток (PBKDF2, 120 000 итераций)."))
                Bullet(t("После пяти неверных попыток вход закрывается на 30 секунд."))
                Bullet(t("Сессия зашифрована ключом из хранилища Android Keystore."))
                Bullet(t("Записи, переписка и фото хранятся только на этом телефоне."))
            }
        }
        Card {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Caption(t("Удаление аккаунта"))
                Text(
                    t("Аккаунт, записи и переписка будут удалены с этого телефона. Отменить будет нельзя."),
                    style = MaterialTheme.typography.bodyMedium,
                    color = Palette.Mist,
                )
                if (!deleting) {
                    GhostButton(t("Удалить аккаунт"), onClick = { deleting = true })
                } else {
                    PasswordField(deletePassword, { deletePassword = it; deleteError = null }, t("Пароль для подтверждения"))
                    deleteError?.let { Text(it, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.error) }
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        GhostButton(t("Отмена"), onClick = { deleting = false; deletePassword = ""; deleteError = null })
                        GlowButton(t("Удалить навсегда"), enabled = deletePassword.isNotEmpty() && !busy, onClick = {
                            busy = true
                            scope.launch {
                                deleteError = account.deleteAccount(deletePassword)
                                busy = false
                            }
                        })
                    }
                }
            }
        }
    }
}

/**
 * Двухфакторный вход на сервер: кроме пароля — код из приложения-
 * аутентификатора. Выключен → «Включить» (пароль) → секрет и ссылка для
 * приложения → код → резервные коды (один раз). Включён → новые резервные
 * коды или выключить (пароль и код).
 */
@Composable
private fun TwoFactorCard(vm: AppViewModel, ui: ru.wishka.memory.ui.TwoFactorUi?) {
    val context = androidx.compose.ui.platform.LocalContext.current
    LaunchedEffect(Unit) { vm.loadTwoFactor() }
    var password by remember { mutableStateOf("") }
    var code by remember { mutableStateOf("") }
    /** Что открыто: null — только состояние; "on" — включение; "off" — выключение; "codes" — новые резервные коды. */
    var mode by rememberSaveable { mutableStateOf<String?>(null) }
    val busy = ui?.busy == true
    Card {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Caption(t("Двухфакторный вход"))
            Text(
                when {
                    ui == null -> t("Узнаём у сервера…")
                    ui.enabled -> tf("Включён. Резервных кодов осталось: %s", ui.recoveryLeft)
                    else -> t("Кроме пароля — код из приложения-аутентификатора. Даже узнав пароль, чужой не войдёт с другого телефона.")
                },
                style = MaterialTheme.typography.bodyMedium,
                color = if (ui?.enabled == true) Palette.Lilac else Palette.Mist,
            )
            ui?.error?.let { Text(it, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.error) }
            when {
                ui == null -> Unit
                // Настройка: секрет получен — добавить в приложение и ввести код
                ui.setupSecret.isNotEmpty() -> {
                    Text(
                        t("Добавьте Memory в приложение-аутентификатор (Google Authenticator, «Пароли», 1Password…): кнопкой ниже или вручную по ключу. Потом введите 6 цифр, которые оно покажет."),
                        style = MaterialTheme.typography.bodyMedium, color = Palette.Ink,
                    )
                    Text(ru.wishka.memory.data.Totp.grouped(ui.setupSecret), style = MaterialTheme.typography.titleMedium, color = Palette.Ink, fontFamily = androidx.compose.ui.text.font.FontFamily.Monospace)
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        Chip(t("Открыть в приложении"), active = false) {
                            val opened = runCatching {
                                context.startActivity(android.content.Intent(android.content.Intent.ACTION_VIEW, android.net.Uri.parse(ui.setupUri)).addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK))
                            }.isSuccess
                            if (!opened) ru.wishka.memory.ui.auth.copyText(context, "Memory", ui.setupSecret, t("Приложения-аутентификатора нет — ключ скопирован"))
                        }
                        Chip(t("Скопировать ключ"), active = false) { ru.wishka.memory.ui.auth.copyText(context, "Memory", ui.setupSecret) }
                    }
                    CodeField(code) { code = it }
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        GlowButton(t("Включить"), enabled = !busy && code.count { it.isDigit() } == 6, onClick = { vm.confirmTwoFactor(code); code = "" })
                        ru.wishka.memory.ui.components.GhostButton(t("Отмена"), onClick = { vm.cancelTwoFactorSetup(); mode = null; code = "" })
                    }
                }
                !ui.enabled && mode == "on" -> {
                    PasswordField(password, { password = it }, t("Пароль Memory"))
                    GlowButton(t("Дальше"), enabled = !busy && password.isNotEmpty(), onClick = { vm.startTwoFactor(password); password = "" })
                }
                !ui.enabled -> GlowButton(t("Включить"), enabled = !busy, onClick = { mode = "on" })
                mode == "off" || mode == "codes" -> {
                    PasswordField(password, { password = it }, t("Пароль Memory"))
                    CodeField(code, recovery = true) { code = it }
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        GlowButton(
                            if (mode == "off") t("Выключить") else t("Получить новые коды"),
                            enabled = !busy && password.isNotEmpty() && code.isNotBlank(),
                            onClick = {
                                if (mode == "off") vm.disableTwoFactor(password, code) else vm.newRecoveryCodes(password, code)
                                password = ""; code = ""; mode = null
                            },
                        )
                        ru.wishka.memory.ui.components.GhostButton(t("Отмена"), onClick = { mode = null; password = ""; code = "" })
                    }
                }
                else -> Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Chip(t("Новые резервные коды"), active = false) { mode = "codes" }
                    Chip(t("Выключить"), active = false) { mode = "off" }
                }
            }
        }
    }
    // Резервные коды — один раз, пока не отметили «сохранил»
    if (ui != null && ui.recovery.isNotEmpty()) {
        ru.wishka.memory.ui.auth.RecoveryCodesDialog(
            ui.recovery, onDone = vm::dismissRecoveryCodes,
            explain = t("Если телефона с приложением-аутентификатором не будет под рукой, войдите по одному из этих кодов вместо 6 цифр. Каждый код работает один раз. Сохраните их там, где их не увидят другие."),
        )
    }
}

/** 6 цифр из приложения-аутентификатора (recovery — или резервный код «abcd-efgh»). */
@Composable
private fun CodeField(value: String, recovery: Boolean = false, onChange: (String) -> Unit) {
    GlassField(
        value, { onChange(it.filter { c -> c.isLetterOrDigit() || c == '-' || c == ' ' }.take(12)) },
        if (recovery) t("Код из приложения или резервный") else t("Код из приложения — 6 цифр"),
        singleLine = true,
        keyboardType = if (recovery) KeyboardType.Ascii else KeyboardType.Number,
        modifier = Modifier.fillMaxWidth().glass(RoundedCornerShape(16.dp)),
    )
}

@Composable
private fun PasswordField(value: String, onChange: (String) -> Unit, placeholder: String) {
    GlassField(
        value, { onChange(it.take(64)) }, placeholder,
        password = true,
        modifier = Modifier.fillMaxWidth().glass(RoundedCornerShape(16.dp)),
    )
}

// ==================== ОФОРМЛЕНИЕ ====================

private fun themeTitle(mode: ru.wishka.memory.ui.theme.ThemeMode): String = when (mode) {
    ru.wishka.memory.ui.theme.ThemeMode.System -> t("Как в системе")
    ru.wishka.memory.ui.theme.ThemeMode.Dark -> t("Тёмное")
    ru.wishka.memory.ui.theme.ThemeMode.Light -> t("Светлое")
}

/** Как в системе, тёмное «ночное» или светлое «рассветное». */
@Composable
private fun ThemePage(prefs: DevicePrefs) {
    val current = ru.wishka.memory.ui.theme.ThemeState.mode
    Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Card {
            ru.wishka.memory.ui.theme.ThemeMode.entries.forEach { mode ->
                ChoiceRow(themeTitle(mode), mode == current) { prefs.setTheme(mode) }
            }
        }
        Hint(
            t("«Как в системе» — днём светлое, ночью тёмное, если так настроен телефон. PRISM, эфиры, звонки и фото на весь экран всегда тёмные.")
        )
    }
}

// ==================== ДАННЫЕ И СЕТЬ ====================

private fun qualityTitle(q: ru.wishka.memory.data.net.MediaQuality): String = when (q) {
    ru.wishka.memory.data.net.MediaQuality.Standard -> t("Стандартное")
    ru.wishka.memory.data.net.MediaQuality.Saver -> t("Экономия трафика")
    ru.wishka.memory.data.net.MediaQuality.OriginalOnWifi -> t("Оригинал по Wi‑Fi")
}

private fun qualityHint(q: ru.wishka.memory.data.net.MediaQuality): String = when (q) {
    ru.wishka.memory.data.net.MediaQuality.Standard -> t("Фото до 2048 точек, видео 720p — чётко на любом экране и быстро уходит.")
    ru.wishka.memory.data.net.MediaQuality.Saver -> t("Фото до 1280 точек, видео 480p — бережёт мобильный интернет.")
    ru.wishka.memory.data.net.MediaQuality.OriginalOnWifi -> t("По Wi‑Fi — без сжатия, в мобильной сети — как «Стандартное».")
}

/**
 * Данные и сеть: качество отправки, загрузки (пауза, продолжить, отменить),
 * очередь, сохранённое для офлайна, демо «без сети».
 */
@Composable
private fun NetworkPage(vm: AppViewModel, state: UiState, prefs: DevicePrefs) {
    val server = if (ru.wishka.memory.net.NetSetup.usesDemo) t("демо на телефоне")
    else ru.wishka.memory.BuildConfig.API_URL.substringAfter("://").substringBefore('/')
    Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Card {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Text(tf("Сервер: %s", server), style = MaterialTheme.typography.bodyLarge, color = Palette.Ink)
                Text(
                    when (state.netStatus) {
                        ru.wishka.memory.ui.NetStatus.Online -> t("Связь есть")
                        ru.wishka.memory.ui.NetStatus.Offline -> t("Нет сети")
                        ru.wishka.memory.ui.NetStatus.ServerDown -> t("Сервер не отвечает")
                    } + " · " + tf("ждут отправки: %s", state.outboxCount),
                    style = MaterialTheme.typography.bodyMedium, color = Palette.Mist,
                )
            }
        }
        Caption(t("Качество фото и видео"), Modifier.padding(horizontal = 24.dp))
        Card {
            ru.wishka.memory.data.net.MediaQuality.entries.forEach { q ->
                ChoiceRow(qualityTitle(q), q == state.mediaQuality) {
                    prefs.setMediaQuality(q)
                    vm.setMediaQuality(q)
                }
            }
        }
        Hint(qualityHint(state.mediaQuality))
        Caption(t("Загрузки"), Modifier.padding(horizontal = 24.dp))
        Card {
            if (state.uploads.isEmpty()) {
                Text(t("Сейчас ничего не загружается."), style = MaterialTheme.typography.bodyMedium, color = Palette.Mist, modifier = Modifier.padding(16.dp))
            }
            state.uploads.forEachIndexed { i, u ->
                if (i > 0) Divider()
                UploadRow(u, vm)
            }
        }
        Hint(t("Оборвалась связь — загрузка продолжится с того же места, даже после перезапуска."))
        Caption(t("Сохранено для офлайна"), Modifier.padding(horizontal = 24.dp))
        Card {
            Row(Modifier.fillMaxWidth().padding(16.dp), verticalAlignment = Alignment.CenterVertically) {
                Text(ru.wishka.memory.data.sizeTitle(state.cacheBytes), style = MaterialTheme.typography.bodyLarge, color = Palette.Ink, modifier = Modifier.weight(1f))
                GhostButton(t("Очистить"), onClick = vm::clearNetCache)
            }
        }
        Hint(t("Лента и переписки, которые вы уже видели, открываются и без сети. Очистка не трогает неотправленное."))
        if (ru.wishka.memory.net.NetSetup.usesDemo) {
            Card {
                SwitchRow(t("Демо: как будто нет сети"), state.demoOffline) {
                    prefs.setDemoOffline(it)
                    vm.setDemoOffline(it)
                }
            }
            Hint(t("Проверьте: без сети запись и сообщение встают в очередь и уходят сами, когда сеть «вернётся»."))
        }
    }
}

@Composable
private fun UploadRow(u: ru.wishka.memory.data.net.UploadJob, vm: AppViewModel) {
    val name = java.io.File(u.path).name
    Column(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 10.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Glyph(if (u.video) LineIcon.Video else LineIcon.Image, Palette.Lilac, size = 20.dp)
            Spacer(Modifier.width(10.dp))
            Column(Modifier.weight(1f)) {
                Text(name, style = MaterialTheme.typography.bodyMedium, color = Palette.Ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
                Text(
                    when (u.state) {
                        ru.wishka.memory.data.net.UploadState.Waiting -> if (u.uploadPath.isEmpty()) t("Ждёт сжатия") else if (u.attempts > 0) t("Ждёт сети") else t("В очереди")
                        ru.wishka.memory.data.net.UploadState.Uploading -> tf("%s из %s", ru.wishka.memory.data.sizeTitle(u.offset), ru.wishka.memory.data.sizeTitle(u.size))
                        ru.wishka.memory.data.net.UploadState.Paused -> t("На паузе")
                        ru.wishka.memory.data.net.UploadState.Done -> t("Загружено")
                        ru.wishka.memory.data.net.UploadState.Failed -> t("Не вышло: файл не найден")
                    },
                    style = MaterialTheme.typography.labelSmall, color = Palette.Mist,
                )
            }
            val paused = u.state == ru.wishka.memory.data.net.UploadState.Paused || u.state == ru.wishka.memory.data.net.UploadState.Failed
            if (u.state != ru.wishka.memory.data.net.UploadState.Done) {
                Box(
                    Modifier.size(36.dp).clip(CircleShape)
                        .clickable(onClickLabel = if (paused) t("Продолжить") else t("Пауза"), role = androidx.compose.ui.semantics.Role.Button) {
                            if (paused) vm.resumeUpload(u.id) else vm.pauseUpload(u.id)
                        },
                    contentAlignment = Alignment.Center,
                ) { Glyph(if (paused) LineIcon.Play else LineIcon.Pause, Palette.Ink, size = 18.dp, description = if (paused) t("Продолжить") else t("Пауза")) }
                Box(
                    Modifier.size(36.dp).clip(CircleShape)
                        .clickable(onClickLabel = t("Отменить загрузку"), role = androidx.compose.ui.semantics.Role.Button) { vm.cancelUpload(u.id) },
                    contentAlignment = Alignment.Center,
                ) { Glyph(LineIcon.Close, Palette.Mist, size = 18.dp, description = t("Отменить загрузку")) }
            }
        }
        if (u.state == ru.wishka.memory.data.net.UploadState.Uploading || u.offset > 0) {
            LinearProgressIndicator(
                progress = { u.progress },
                modifier = Modifier.fillMaxWidth().height(3.dp).clip(RoundedCornerShape(50)),
                color = Palette.Lilac,
                trackColor = Palette.Line,
            )
        }
    }
}

// ==================== СКРЫТЫЕ СЛОВА ====================

/**
 * Скрытые слова, оскорбления, спам: в комментариях к своим записям, в
 * группах и запросах на переписку такое сворачивается («Показать»).
 */
@Composable
private fun HiddenWordsPage(vm: AppViewModel, state: UiState) {
    var word by remember { mutableStateOf("") }
    val p = state.privacy
    Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Card {
            SwitchRow(t("Скрывать оскорбления"), p.hideOffensive) { vm.setPrivacy(p.copy(hideOffensive = it)) }
            Divider()
            SwitchRow(t("Скрывать спам"), p.hideSpam) { vm.setPrivacy(p.copy(hideSpam = it)) }
        }
        Hint(t("Скрытое не удаляется: оно свёрнуто, и его можно открыть. Ваше и сказанное друзьями в личной переписке фильтр не трогает."))
        Caption(t("Свои слова"), Modifier.padding(horizontal = 24.dp))
        Card {
            Row(Modifier.fillMaxWidth().padding(12.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                GlassField(word, { word = it.take(ru.wishka.memory.data.Moderation.MAX_WORD) }, t("Слово или фраза"), singleLine = true, modifier = Modifier.weight(1f).glass(RoundedCornerShape(50)))
                GlowButton(t("Добавить"), enabled = word.isNotBlank(), onClick = { vm.addHiddenWord(word); word = "" })
            }
            p.hiddenWords.forEach { w ->
                Divider()
                Row(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                    Text(w, style = MaterialTheme.typography.bodyLarge, color = Palette.Ink, modifier = Modifier.weight(1f))
                    Box(
                        Modifier.size(36.dp).clip(CircleShape).clickable(onClickLabel = tf("Убрать «%s»", w), role = androidx.compose.ui.semantics.Role.Button) { vm.removeHiddenWord(w) },
                        contentAlignment = Alignment.Center,
                    ) { Glyph(LineIcon.Close, Palette.Mist, size = 16.dp, description = tf("Убрать «%s»", w)) }
                }
            }
        }
        Hint(t("Слово ловится и в формах: «кот» скроет «коты», но не «скот». Работает на всех ваших телефонах."))
    }
}

// ==================== УСТРОЙСТВА ====================

@Composable
private fun DevicesPage(vm: AppViewModel, state: UiState) {
    Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
        if (state.signedOut) {
            Hint(t("Вход на сервер закрыт — введите пароль на плашке «Войдите на сервер» в ленте. Неотправленное сохранится."))
        }
        Card {
            if (state.devices.isEmpty()) {
                Text(t("Загружаем…"), style = MaterialTheme.typography.bodyMedium, color = Palette.Mist, modifier = Modifier.padding(16.dp))
            }
            state.devices.forEachIndexed { i, d ->
                if (i > 0) Divider()
                Row(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
                    Glyph(if (d.platform == "web") LineIcon.Globe else LineIcon.Phone, Palette.Lilac, size = 22.dp)
                    Spacer(Modifier.width(12.dp))
                    Column(Modifier.weight(1f)) {
                        Text(d.name, style = MaterialTheme.typography.bodyLarge, color = Palette.Ink)
                        Text(
                            if (d.current) t("этот телефон") else tf("был в сети %s", ru.wishka.memory.data.agoTitle(ru.wishka.memory.data.minutesSince(d.lastSeen, 0))),
                            style = MaterialTheme.typography.labelSmall, color = if (d.current) Palette.Lilac else Palette.Mist,
                        )
                    }
                    if (!d.current) GhostButton(t("Выйти"), onClick = { vm.revokeDevice(d.id) })
                }
            }
        }
        if (state.devices.count { !it.current } > 0) {
            Card {
                Box(Modifier.fillMaxWidth().padding(12.dp), contentAlignment = Alignment.Center) {
                    GhostButton(t("Выйти на всех, кроме этого"), onClick = vm::revokeOtherDevices)
                }
            }
        }
        Hint(t("Не узнаёте устройство — выйдите с него и смените пароль в «Безопасности»."))
    }
}

// ==================== ПРИВАТНОСТЬ ====================

@Composable
private fun PrivacyPage(privacy: Privacy, onChange: (Privacy) -> Unit, onRecsDoc: () -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Card {
            SwitchRow(t("Закрытый профиль"), privacy.closedProfile) { onChange(privacy.copy(closedProfile = it)) }
        }
        Hint(
            if (privacy.closedProfile) t("Записи и чек-ины видят только ваши друзья. Заявки в друзья можно принять или отклонить в профиле.")
            else t("Закройте профиль, чтобы записи и чек-ины видели только ваши друзья. Нынешние друзья останутся.")
        )
        Card {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
                AudiencePicker(t("Кто видит сведения о себе"), t("Город, день рождения, сайт и интересы"), privacy.profileInfo) {
                    onChange(privacy.copy(profileInfo = it))
                }
                FadeLine()
                AudiencePicker(t("Кто видит моих друзей"), null, privacy.followLists) {
                    onChange(privacy.copy(followLists = it))
                }
                FadeLine()
                AudiencePicker(t("Кто может написать мне"), null, privacy.messages) {
                    onChange(privacy.copy(messages = it))
                }
                FadeLine()
                AudiencePicker(t("Кто может мне звонить"), null, privacy.calls) {
                    onChange(privacy.copy(calls = it))
                }
                FadeLine()
                AudiencePicker(t("Кто может комментировать записи"), null, privacy.comments) {
                    onChange(privacy.copy(comments = it))
                }
            }
        }
        Card {
            SwitchRow(t("Показывать, что я в сети"), privacy.showOnline) { onChange(privacy.copy(showOnline = it)) }
            Divider()
            SwitchRow(t("Показывать день рождения"), privacy.showBirthday) { onChange(privacy.copy(showBirthday = it)) }
        }
        Hint(t("«Друзья» — люди, с которыми вы друзья: вы приняли их заявку или они вашу. Чтобы скрыть от одного человека всё сразу, добавьте его в чёрный список."))
        Card {
            SwitchRow(t("Персональные рекомендации"), privacy.personalRecs) { onChange(privacy.copy(personalRecs = it)) }
        }
        Hint(
            if (privacy.personalRecs) t("Полка советует фильмы и книги по вашим оценкам и вкусу похожих людей. Лента рекомендациями не сортируется.")
            else t("Рекомендации выключены: подборка «Для вас», совет после чек-ина и «Похожий вкус» не показываются.")
        )
        Text(
            t("Как работают рекомендации"),
            style = MaterialTheme.typography.bodyMedium,
            color = Palette.Lilac,
            modifier = Modifier.padding(horizontal = 24.dp).clip(RoundedCornerShape(6.dp)).clickable(onClick = onRecsDoc),
        )
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun AudiencePicker(title: String, subtitle: String?, value: Audience, onPick: (Audience) -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text(title, style = MaterialTheme.typography.titleMedium, color = Palette.Ink)
        if (subtitle != null) Text(subtitle, style = MaterialTheme.typography.bodyMedium, color = Palette.Mist)
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Audience.entries.forEach { a -> Chip(a.title, active = a == value) { onPick(a) } }
        }
    }
}

// ==================== ЧЁРНЫЙ СПИСОК ====================

private fun LazyListScope.blacklistPage(vm: AppViewModel, people: List<User>) {
    if (people.isEmpty()) {
        item {
            Hint(t("Здесь пусто. Чтобы заблокировать человека, откройте его страницу и нажмите «⋯» вверху справа — или долго удерживайте переписку с ним в «Чатах»."))
        }
    } else {
        item { Hint(t("Записи, комментарии и сообщения этих людей вам не видны, и они не могут вам написать.")) }
    }
    items(people, key = { it.id }) { person ->
        GlassCard(modifier = Modifier.padding(horizontal = 16.dp).fillMaxWidth()) {
            Row(Modifier.padding(12.dp), verticalAlignment = Alignment.CenterVertically) {
                Avatar(person, size = 44.dp)
                Spacer(Modifier.width(12.dp))
                Column(Modifier.weight(1f)) {
                    Text(person.name, style = MaterialTheme.typography.titleMedium, color = Palette.Ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    Text("@${person.handle}", style = MaterialTheme.typography.bodyMedium, color = Palette.Mist)
                }
                GhostButton(t("Разблокировать"), onClick = { vm.unblock(person.id) })
            }
        }
    }
}

// ==================== УВЕДОМЛЕНИЯ ====================

@Composable
private fun NotificationsPage(vm: AppViewModel, state: UiState) {
    val n = state.notifications
    fun set(change: (Notifications) -> Notifications) = vm.setNotifications(change(n))
    val mutedGroups = state.groups.filter { it.joined && it.muted }
    val mutedChats = state.chats.filter { it.muted }
    Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Card {
            SwitchRow(t("Все уведомления"), n.all) { v -> set { it.copy(all = v) } }
        }
        Card {
            SwitchRow(t("Сообщения"), n.messages, enabled = n.all) { v -> set { it.copy(messages = v) } }
            Divider()
            SwitchRow(t("Новые PRISM друзей"), n.prism, enabled = n.all) { v -> set { it.copy(prism = v) } }
            Divider()
            SwitchRow(t("Лайки и комментарии"), n.reactions, enabled = n.all) { v -> set { it.copy(reactions = v) } }
            Divider()
            SwitchRow(t("Заявки в друзья"), n.follows, enabled = n.all) { v -> set { it.copy(follows = v) } }
            Divider()
            SwitchRow(t("Группы: новые записи и участники"), n.groups, enabled = n.all) { v -> set { it.copy(groups = v) } }
            Divider()
            SwitchRow(t("Друзья: чек-ины, фильмы, книги, тренировки"), n.friends, enabled = n.all) { v -> set { it.copy(friends = v) } }
            Divider()
            SwitchRow(t("Итоги месяца и года"), n.recap, enabled = n.all) { v -> set { it.copy(recap = v) } }
        }
        Card {
            NavRow(LineIcon.Volume, t("Звуки"), t("Свой у каждого вида")) { vm.openSettings(SettingsPage.Sounds) }
        }
        Hint(t("Уведомления — про то, что важно именно вам: друг отметил фильм, который вы обсуждали, в вашей группе новый участник, готовы итоги месяца. Никаких «вы давно не заходили»."))
        if (mutedGroups.isNotEmpty() || mutedChats.isNotEmpty()) {
            Caption(t("Без звука"), Modifier.padding(horizontal = 24.dp))
            Card {
                Column {
                    mutedGroups.forEachIndexed { i, g ->
                        if (i > 0) Divider()
                        MutedRow(g.name, t("Группа")) { vm.toggleGroupMute(g.id) }
                    }
                    mutedChats.forEachIndexed { i, c ->
                        if (i > 0 || mutedGroups.isNotEmpty()) Divider()
                        MutedRow(c.shown.name, t("Переписка")) { vm.toggleChatMute(c.id) }
                    }
                }
            }
        } else {
            Hint(t("Отключить уведомления отдельной группы можно на её странице, отдельной переписки — долгим нажатием в «Чатах»."))
        }
    }
}

@Composable
private fun MutedRow(title: String, kind: String, onUnmute: () -> Unit) {
    Row(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
        Glyph(LineIcon.BellOff, Palette.Mist, size = 20.dp)
        Spacer(Modifier.width(12.dp))
        Column(Modifier.weight(1f)) {
            Text(title, style = MaterialTheme.typography.bodyLarge, color = Palette.Ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
            Text(kind, style = MaterialTheme.typography.bodyMedium, color = Palette.Mist)
        }
        GhostButton(t("Включить"), onClick = onUnmute)
    }
}

// ==================== ЗВУКИ ====================

/**
 * Свой звук у каждого вида уведомлений — их узнаёшь, не глядя на экран.
 * Касание варианта — сразу слышно, как звучит.
 */
@Composable
private fun SoundsPage(vm: AppViewModel, state: UiState) {
    val context = LocalContext.current
    val prefs = remember { SoundPrefs(context) }
    var version by remember { mutableStateOf(0) }
    var editing by remember { mutableStateOf<NudgeKind?>(null) }
    val current = remember(version) { prefs.all() }
    Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Card {
            SOUND_KINDS.forEachIndexed { i, kind ->
                if (i > 0) Divider()
                NavRow(LineIcon.Volume, kind.soundTitle, current.getValue(kind).title) { editing = kind }
            }
        }
        Hint(t("57 звуков Memory в девяти стилях — от стекла и маримбы до лоу-фай и 8-бита. Звук играет и в пуше, и в плашке, когда приложение открыто."))
        if (!state.notifications.all) Hint(t("Сейчас все уведомления выключены — звуков не будет."))
    }
    editing?.let { kind ->
        MemoryAlertDialog(
            onDismissRequest = { editing = null },
            containerColor = Palette.Night,
            title = { Text(kind.soundTitle, style = MaterialTheme.typography.titleMedium, color = Palette.Ink) },
            text = {
                Column(Modifier.verticalScroll(rememberScrollState())) {
                    // По стилям: стекло, маримба, пузыри… и в конце — звук телефона и тишина
                    ru.wishka.memory.data.SoundStyle.entries.forEach { style ->
                        Text(
                            style.title.uppercase(),
                            style = MaterialTheme.typography.labelSmall,
                            color = Palette.Lilac,
                            modifier = Modifier.padding(start = 16.dp, top = 14.dp, bottom = 2.dp),
                        )
                        NotifySound.inStyle(style).forEach { sound ->
                            // Бесплатно — по одному-два звука каждого стиля и звук по умолчанию
                            val locked = state.plan == ru.wishka.memory.data.PlanTier.Free && !sound.free && sound != NotifySound.default(kind)
                            ChoiceRow(
                                sound.title + (if (sound == NotifySound.default(kind)) " · " + t("по умолчанию") else "") + (if (locked) " · PLUS" else ""),
                                current.getValue(kind) == sound,
                            ) {
                                SoundPlayer.play(context, sound)
                                if (!locked || vm.require(ru.wishka.memory.data.PremiumFeature.Sounds)) {
                                    MemoryNotifications.changeSound(context, kind, sound)
                                    version++
                                } else editing = null
                            }
                        }
                    }
                }
            },
            confirmButton = { TextButton(onClick = { editing = null }) { Text(t("Готово"), color = Palette.Lilac) } },
        )
    }
}

// ==================== РАЗМЕР ТЕКСТА ====================

fun textScaleTitle(scale: Float): String = when {
    scale < 0.95f -> t("Мелкий")
    scale < 1.05f -> t("Обычный")
    scale < 1.2f -> t("Крупный")
    else -> t("Очень крупный")
}

@Composable
private fun TextSizePage(prefs: DevicePrefs) {
    Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Card {
            Column {
                DevicePrefs.TEXT_SCALES.forEachIndexed { i, scale ->
                    if (i > 0) Divider()
                    ChoiceRow(textScaleTitle(scale), selected = L10n.textScale == scale) { prefs.setTextScale(scale) }
                }
            }
        }
        // Образец — сразу в выбранном размере
        Card {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Caption(t("Образец"))
                Text(t("Вера Лунная"), style = MaterialTheme.typography.titleMedium, color = Palette.Ink)
                Text(
                    t("Сегодня небо было как акварель: фиолетовый перетекал в синий прямо над крышами."),
                    style = MaterialTheme.typography.bodyLarge,
                    color = Palette.Ink,
                )
                Text(t("@vera.moon · 12 мин"), style = MaterialTheme.typography.bodyMedium, color = Palette.Mist)
            }
        }
        Hint(t("Размер текста меняется во всём приложении, на этом телефоне."))
    }
}

// ==================== ЯЗЫК ====================

@Composable
private fun LanguagePage(prefs: DevicePrefs) {
    Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Card {
            Column {
                Lang.entries.forEachIndexed { i, lang ->
                    if (i > 0) Divider()
                    ChoiceRow(lang.title, selected = L10n.choice == lang) { prefs.setLanguage(lang) }
                }
            }
        }
        Hint(t("Переводится интерфейс. Записи и сообщения остаются на том языке, на котором их написали."))
    }
}

// ==================== О ПРИЛОЖЕНИИ ====================

@Composable
private fun AboutPage(version: String, vm: AppViewModel) {
    Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Card {
            Column(
                Modifier.fillMaxWidth().padding(vertical = 24.dp, horizontal = 16.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(6.dp),
            ) {
                Text("MEMORY", style = MaterialTheme.typography.displaySmall, color = Palette.Ink)
                Text(tf("Версия %s", version), style = MaterialTheme.typography.bodyMedium, color = Palette.Mist)
                Text(
                    t("Соцсеть о моментах: лента, истории, PRISM, чаты и группы."),
                    style = MaterialTheme.typography.bodyMedium,
                    color = Palette.Mist,
                )
            }
        }
        Card {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Caption(t("Данные"))
                Bullet(t("Пока у Memory нет сервера, всё хранится на этом телефоне."))
                Bullet(t("Фото и видео копируются в память приложения и не видны другим приложениям."))
            }
        }
        Card {
            NavRow(LineIcon.Document, t("Документы"), "${Legal.MIN_AGE}+") { vm.openSettings(SettingsPage.Legal) }
            Divider()
            NavRow(LineIcon.Info, t("Лицензии и авторы"), "") { vm.openLegal(LegalDoc.Licenses) }
        }
        Hint(t("Карты © участники OpenStreetMap. Гифки — Powered by GIPHY. Шрифты Unbounded и Inter — SIL Open Font License."))
    }
}

// ==================== ДОКУМЕНТЫ ====================

/**
 * Соглашение, политика, согласие, правила, рекомендации и лицензии — те
 * же тексты, что на сайте (docs/legal). Контакты для обращений и жалоб.
 */
@Composable
private fun LegalPage(vm: AppViewModel) {
    Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Card {
            LegalDoc.entries.forEachIndexed { i, doc ->
                if (i > 0) Divider()
                NavRow(LineIcon.Document, doc.title, "") { vm.openLegal(doc) }
            }
        }
        Card {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Caption(t("Связаться"))
                Bullet(tf("Вопросы о данных и отзыв согласия: %s", Legal.PRIVACY_EMAIL))
                Bullet(tf("Жалобы на контент: %s — или «Пожаловаться» в меню записи, сообщения, PRISM", Legal.ABUSE_EMAIL))
                Bullet(tf("Оператор: %s", Legal.OPERATOR))
            }
        }
        Card {
            NavRow(LineIcon.Shield, t("Удалить аккаунт и отозвать согласие"), "") { vm.openSettings(SettingsPage.Security) }
        }
        Hint(tf("Memory — для людей от %s лет. Версия документов: %s.", Legal.MIN_AGE, Legal.VERSION))
        if (!Legal.filled) Hint(t("Черновик: данные оператора ещё не заполнены."))
    }
}

// ==================== ДРУЗЬЯ И ИДЕИ ====================

/**
 * Пригласить друзей, свои цифры роста и «Предложить идею». K = i × c:
 * сколько приглашений отправлено и какая доля приходит — вторую цифру
 * посчитает сервер, до него показываем оценку.
 */
@Composable
private fun GrowthPage(vm: AppViewModel, state: UiState, version: String) {
    val context = androidx.compose.ui.platform.LocalContext.current
    val uri = androidx.compose.ui.platform.LocalUriHandler.current
    val stats = growthStats(state.growth)
    var text by rememberSaveable { mutableStateOf("") }
    Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Card {
            Column(Modifier.fillMaxWidth().padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Caption(t("Ваш код приглашения"))
                Text(state.inviteCode, style = MaterialTheme.typography.displaySmall, color = Palette.Ink)
                Text(
                    t("Друг откроет ссылку — Memory запомнит, кто его позвал. Лучше всего работают приглашения к делу: дорисовать рисунок, взять книгу, пойти на вылазку."),
                    style = MaterialTheme.typography.bodyMedium, color = Palette.Mist,
                )
                GlowButton(t("Пригласить друзей"), onClick = { shareInvite(context, vm, InviteAction.App) })
            }
        }
        Card {
            Column(Modifier.fillMaxWidth().padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Caption(t("Ваш вклад в рост"))
                Bullet(tf("Приглашений отправлено: %s", stats.invitesSent))
                Bullet(tf("Карточек отправлено: %s", stats.cardsShared))
                Bullet(tf("Чек-инов: %s", stats.checkIns))
                state.invitedBy?.let { Bullet(tf("Вас позвал(а) %s", it.from.ifEmpty { it.code })) }
                Text(
                    tf("Оценка K ≈ %s: приглашения × доля пришедших (берём 10%%, точную посчитает сервер).", amountNumber(Math.round(stats.kEstimate() * 100) / 100.0)),
                    style = MaterialTheme.typography.bodyMedium, color = Palette.Mist,
                )
            }
        }
        Card {
            Column(Modifier.fillMaxWidth().padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Caption(t("Идеи и ошибки"))
                Text(
                    t("Что добавить или что сломалось? Идея, которую предлагают многие, точно попадёт в приложение. Откроется GitHub — понадобится учётная запись."),
                    style = MaterialTheme.typography.bodyMedium, color = Palette.Mist,
                )
                GlassField(text, { text = it.take(1000) }, t("Опишите в паре предложений"), Modifier.fillMaxWidth().glass(RoundedCornerShape(18.dp)))
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    GlowButton(t("Предложить идею"), enabled = text.isNotBlank(), onClick = {
                        vm.logFeedback(true)
                        runCatching { uri.openUri(Feedback.link(true, text.trim(), version)) }
                        text = ""
                    })
                    GhostButton(t("Сообщить об ошибке"), onClick = {
                        vm.logFeedback(false)
                        runCatching { uri.openUri(Feedback.link(false, text.trim().ifEmpty { t("Опишите, что случилось") }, version)) }
                        text = ""
                    })
                }
            }
        }
    }
}

// ==================== ОБЩЕЕ ====================

@Composable
private fun Card(content: @Composable () -> Unit) {
    GlassCard(modifier = Modifier.padding(horizontal = 16.dp).fillMaxWidth()) {
        Column { content() }
    }
}

@Composable
private fun Divider() = FadeLine(Modifier.padding(horizontal = 16.dp))

@Composable
private fun Caption(text: String, modifier: Modifier = Modifier) {
    Text(text.uppercase(), style = MaterialTheme.typography.labelSmall, color = Palette.Mist, modifier = modifier)
}

@Composable
private fun Hint(text: String) {
    Text(text, style = MaterialTheme.typography.bodyMedium, color = Palette.Mist, modifier = Modifier.padding(horizontal = 24.dp))
}

@Composable
private fun Bullet(text: String) {
    Row {
        Text("◇", style = MaterialTheme.typography.bodyMedium, color = Palette.Lilac)
        Spacer(Modifier.width(10.dp))
        Text(text, style = MaterialTheme.typography.bodyMedium, color = Palette.Ink)
    }
}

/** Строка-переход: значок, название, значение справа и стрелка. */
@Composable
private fun NavRow(icon: LineIcon, title: String, value: String, onClick: () -> Unit) {
    Box(Modifier.clickable(onClick = onClick)) {
        SettingRow(icon, title) {
            if (value.isNotEmpty()) {
                Text(value, style = MaterialTheme.typography.bodyMedium, color = Palette.Mist, maxLines = 1)
                Spacer(Modifier.width(6.dp))
            }
            // Стрелка «назад», развёрнутая вправо
            Glyph(LineIcon.Back, Palette.Mist, size = 16.dp, modifier = Modifier.padding(start = 2.dp).graphicsLayer { scaleX = -1f })
        }
    }
}

@Composable
private fun SwitchRow(title: String, checked: Boolean, enabled: Boolean = true, onChange: (Boolean) -> Unit) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            // Вся строка — один переключатель: диктор читает название и «вкл/выкл»
            .toggleable(value = checked, enabled = enabled, role = androidx.compose.ui.semantics.Role.Switch, onValueChange = onChange)
            .padding(horizontal = 16.dp, vertical = 8.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(
            title,
            style = MaterialTheme.typography.bodyLarge,
            color = if (enabled) Palette.Ink else Palette.Mist,
            modifier = Modifier.weight(1f),
        )
        MemorySwitch(checked, enabled, onChange = null)
    }
}

@Composable
fun MemorySwitch(checked: Boolean, enabled: Boolean = true, onChange: ((Boolean) -> Unit)?) {
    Switch(
        checked = checked,
        onCheckedChange = onChange,
        enabled = enabled,
        colors = SwitchDefaults.colors(
            checkedThumbColor = Palette.Ink,
            checkedTrackColor = Palette.AccentA,
            uncheckedThumbColor = Palette.Mist,
            uncheckedTrackColor = Palette.Plum,
            uncheckedBorderColor = Palette.Line,
        ),
    )
}

/** Вариант из нескольких: галочка у выбранного. */
@Composable
private fun ChoiceRow(title: String, selected: Boolean, onClick: () -> Unit) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(16.dp))
            .clickable(onClick = onClick)
            .padding(horizontal = 16.dp, vertical = 14.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(title, style = MaterialTheme.typography.bodyLarge, color = if (selected) Palette.Ink else Palette.Mist, modifier = Modifier.weight(1f))
        if (selected) Glyph(LineIcon.Check, Palette.Lilac, size = 20.dp)
    }
}
