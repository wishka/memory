package ru.wishka.memory

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import ru.wishka.memory.data.Attachment
import ru.wishka.memory.data.Comment
import ru.wishka.memory.data.Demo
import ru.wishka.memory.data.MediaKind
import ru.wishka.memory.data.MediaShape
import ru.wishka.memory.data.PhotoParts
import ru.wishka.memory.data.PhotoTune
import ru.wishka.memory.data.PhotoTunes
import ru.wishka.memory.data.StateStore
import ru.wishka.memory.data.StickerGesture
import ru.wishka.memory.data.net.Net
import ru.wishka.memory.data.net.OpKind
import ru.wishka.memory.ui.AppViewModel
import kotlin.math.abs

/**
 * Раунд 32: жесты в редакторе стикеров, правка заставки группы,
 * фото и гифки в комментариях, фото в записях без обрезки.
 */
class Round32Test {
    // Float: у тысяч пикселей своя погрешность — сравниваем с запасом по величине
    private fun near(a: Float, b: Float) = assertTrue("$a ≈ $b", abs(a - b) <= 1e-4f * maxOf(1f, abs(b)))

    // ── Стикеры: щипок и сдвиг ─────────────────────────────────────

    @Test
    fun stickerPinchKeepsPointUnderFingers() {
        val p = PhotoParts(zoom = 1f)
        // Щипок ×2 вокруг середины — сдвига нет
        val centered = StickerGesture.apply(p, 0f, 0f, 2f, 0.5f, 0.5f, StickerGesture.PHOTO_MIN, StickerGesture.PHOTO_MAX)
        near(centered.zoom, 2f); near(centered.dx, 0f); near(centered.dy, 0f)
        // Вокруг правого края: фото уезжает влево, точка под пальцами стоит
        val edge = StickerGesture.apply(p, 0f, 0f, 2f, 1f, 0.5f, StickerGesture.PHOTO_MIN, StickerGesture.PHOTO_MAX)
        near(edge.dx, -0.5f)
        // Пределы масштаба и сдвига
        near(StickerGesture.apply(p, 0f, 0f, 10f, 0.5f, 0.5f, 1f, 4f).zoom, 4f)
        near(StickerGesture.apply(p, 0f, 0f, 0.1f, 0.5f, 0.5f, 1f, 4f).zoom, 1f)
        near(StickerGesture.apply(p, 5f, -5f, 1f, 0.5f, 0.5f, 1f, 4f).dx, 1f)
        near(StickerGesture.apply(p, 5f, -5f, 1f, 0.5f, 0.5f, 1f, 4f).dy, -1f)
    }

    // ── Заставка группы: кадр, поворот, цвет ───────────────────────

    @Test
    fun coverCropCoversFrame() {
        // Фото 4000×3000 в кадр 16:9: по ширине целиком, по высоте — середина
        val box = PhotoTunes.crop(4000, 3000, 16f / 9f, PhotoTune())
        near(box.width, 4000f)
        near(box.height, 2250f)
        near(box.left, 0f)
        near(box.top, 375f)
        // Сдвиг до упора вниз открывает верх фото, но не пустоту
        val up = PhotoTunes.crop(4000, 3000, 16f / 9f, PhotoTune(panY = 10f))
        near(up.top, 0f)
        // Увеличение ×2 — вдвое меньший кусок
        val zoomed = PhotoTunes.crop(4000, 3000, 16f / 9f, PhotoTune(zoom = 2f))
        near(zoomed.width, 2000f)
        near(zoomed.height, 1125f)
    }

    @Test
    fun coverGestureAndRotate() {
        val t = PhotoTunes.gesture(4000, 3000, 16f / 9f, PhotoTune(), 0f, 0f, 3f, 0f, 0f)
        near(t.zoom, 3f)
        // Не больше MAX_ZOOM и не меньше 1
        near(PhotoTunes.gesture(4000, 3000, 16f / 9f, t, 0f, 0f, 100f, 0f, 0f).zoom, PhotoTunes.MAX_ZOOM)
        near(PhotoTunes.gesture(4000, 3000, 16f / 9f, t, 0f, 0f, 0.01f, 0f, 0f).zoom, 1f)
        // Поворот сбрасывает кадр; четыре поворота — обратно
        val r = PhotoTunes.rotate(t)
        assertEquals(90, r.rotation)
        near(r.zoom, 1f)
        assertEquals(0, (1..3).fold(r) { acc, _ -> PhotoTunes.rotate(acc) }.rotation)
        assertEquals(3000 to 4000, PhotoTunes.rotatedSize(4000, 3000, 90))
        assertTrue(PhotoTune().untouched)
    }

    @Test
    fun coverColorMatrix() {
        // Без правок — единичная матрица
        val id = PhotoTunes.matrix(PhotoTune())
        near(id[0], 1f); near(id[5], 1f); near(id[10], 1f); near(id[3], 0f)
        // Ярче — сдвиг вверх; в Android — в единицах 0…255
        val bright = PhotoTunes.matrix(PhotoTune(bright = 0.5f))
        assertTrue(bright[3] > 0f)
        val a = PhotoTunes.androidMatrix(bright)
        assertEquals(20, a.size)
        near(a[4], bright[3] * 255f)
        near(a[18], 1f)
    }

    // ── Фото в записях: рамка по форме снимка ──────────────────────

    @Test
    fun postFrameFollowsPhotoShape() {
        near(MediaShape.frame(1600, 900), 1600f / 900f)
        // Очень высокое — не уже 4:5, очень широкое — не шире 1.91:1
        near(MediaShape.frame(1000, 3000), 0.8f)
        near(MediaShape.frame(4000, 1000), 1.91f)
        // Размер неизвестен — квадрат
        near(MediaShape.frame(0, 0), 1f)
    }

    // ── Комментарии с фото и гифками ───────────────────────────────

    private val me = Demo.people.first()
    private val photo = Attachment("p1", MediaKind.Photo, "/data/media/p1.jpg", mime = "image/jpeg")
    private val gif = Attachment("g1", MediaKind.Photo, "/data/media/g1.gif", mime = "image/gif")

    @Test
    fun commentMediaSurvivesCodec() {
        val c = StateStore.Codec(me)
        val comment = Comment(7, me, "смотри", createdAt = 1, media = listOf(photo, gif))
        val back = c.commentOf(c.commentJson(comment))
        assertEquals(listOf("p1", "g1"), back.media.map { it.id })
        assertTrue(back.media[1].isGif)
        // Старые комментарии без media — пустой список
        val old = c.commentJson(comment).apply { remove("media") }
        assertTrue(c.commentOf(old).media.isEmpty())
    }

    @Test
    fun commentWithMediaGoesThroughOutbox() {
        var now = 1_000L
        val net = Net.demo({ now }, { me })
        val comment = Comment(42, me, "", createdAt = now, media = listOf(photo, gif))
        val key = net.queueComment(10_000_005L, comment)
        val op = net.outbox.get(key)!!
        assertEquals(OpKind.CreateComment, op.kind)
        assertEquals(42L, op.target)
        // Фото и гифка — в загрузки, следом комментарий
        assertEquals(2, net.uploads.all().count { it.owner == key })
        val body = net.api.commentBody(comment)
        assertEquals(2, body.getJSONArray("media").length())
        assertEquals("", body.getString("text"))
        // Удалили, пока не ушёл, — ни очереди, ни загрузок
        net.discard(key)
        assertEquals(null, net.outbox.get(key))
        assertEquals(0, net.uploads.all().count { it.owner == key })
        now++
    }

    @Test
    fun commentWithMediaShowsAtOnce() {
        val vm = AppViewModel(clock = { 1_000L }, demoReplies = false)
        val post = vm.state.value.posts.first()
        val before = post.comments
        vm.addComment(post.id, "", media = listOf(photo, gif, photo.copy(id = "p2"), photo.copy(id = "p3"), photo.copy(id = "p4")))
        val after = vm.state.value.findPost(post.id)!!
        assertEquals(before + 1, after.comments)
        // Не больше четырёх
        assertEquals(4, after.commentList.last().media.size)
        // Без текста и без файлов — не комментарий
        vm.addComment(post.id, "  ")
        assertEquals(before + 1, vm.state.value.findPost(post.id)!!.comments)
    }
}
