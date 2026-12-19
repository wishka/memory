package ru.wishka.memory

import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import ru.wishka.memory.data.Totp
import ru.wishka.memory.data.auth.KeyValueStore
import ru.wishka.memory.data.net.Net
import ru.wishka.memory.i18n.L10n
import ru.wishka.memory.i18n.Lang
import ru.wishka.memory.ui.AppViewModel
import ru.wishka.memory.ui.TwoFactorUi

/** Двухфакторный вход: коды TOTP, включение в «Безопасности», вход с кодом (на демо-сервере). */
class TwoFactorTest {
    private var now = 1_800_000_000_000L

    private class MapStore : KeyValueStore {
        val map = HashMap<String, String>()
        override fun get(key: String) = map[key]
        override fun put(key: String, value: String) { map[key] = value }
        override fun remove(key: String) { map.remove(key) }
    }

    @Before
    fun russian() {
        L10n.choice = Lang.Ru
    }

    @Test
    fun totpMatchesRfc6238() {
        val key = "12345678901234567890".toByteArray()
        assertEquals("287082", Totp.code(key, 59L / 30))
        assertEquals("081804", Totp.code(key, 1111111109L / 30))
        assertEquals("005924", Totp.code(key, 1234567890L / 30))
        val secret = Totp.newSecret()
        assertEquals(32, secret.length)
        assertEquals(20, Totp.base32Decode(secret)!!.size)
        assertEquals(secret, Totp.base32(Totp.base32Decode(secret.lowercase().chunked(4).joinToString(" "))!!))
        // Окно ±30 с; использованный шаг второй раз не проходит
        val step = Totp.check(Totp.code(secret, now), secret, now + 20_000)
        assertNotNull(step)
        assertNull(Totp.check(Totp.code(secret, now), secret, now, lastStep = step!!))
        assertNull(Totp.check("12345", secret, now))
        assertTrue(Regex("[a-z2-7]{4}-[a-z2-7]{4}").matches(Totp.recoveryCode()))
    }

    @Test
    fun enableThenSignInWithCode() = runBlocking {
        val vm = AppViewModel(clock = { now }, demoReplies = false)
        vm.attachNet(Net.demo({ now }, { vm.state.value.me }, tokens = MapStore(), login = "demo"))
        vm.startSessionNow("demo", "x", fresh = false)
        assertTrue(vm.net.session.signedIn)

        vm.loadTwoFactorNow()
        assertFalse(vm.state.value.twoFactor!!.enabled)
        var ui = vm.startTwoFactorNow(TwoFactorUi(), "x")
        assertTrue(ui.setupUri.startsWith("otpauth://totp/Memory:"))
        // После включения секрет с экрана убирается — запомним его, как приложение-аутентификатор
        val secret = ui.setupSecret
        ui = vm.confirmTwoFactorNow(ui, Totp.code(secret, now))
        assertTrue(ui.setupSecret.isEmpty())
        assertTrue(ui.enabled)
        assertEquals(10, ui.recovery.size)

        // Вошли с другого раза: без кода — карточка просит код, аккаунт заново не заводится
        vm.net.session.clear()
        vm.startSessionNow("demo", "x", fresh = false)
        assertTrue(vm.state.value.twoFactorNeeded)
        assertTrue(vm.state.value.signedOut)
        assertFalse(vm.net.session.signedIn)

        // Код из приложения (следующее окно — прежний уже использован)
        now += Totp.STEP_MS
        vm.startSessionNow("demo", "x", fresh = false, code = Totp.code(secret, now))
        assertFalse(vm.state.value.twoFactorNeeded)
        assertFalse(vm.state.value.signedOut)
        assertTrue(vm.net.session.signedIn)

        // Резервный код — тоже, но только один раз
        vm.net.session.clear()
        vm.startSessionNow("demo", "x", fresh = false, code = ui.recovery[0])
        assertTrue(vm.net.session.signedIn)
        vm.net.session.clear()
        vm.startSessionNow("demo", "x", fresh = false, code = ui.recovery[0])
        assertTrue(vm.state.value.twoFactorNeeded)
    }
}
