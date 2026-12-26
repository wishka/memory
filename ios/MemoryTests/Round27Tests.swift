import UIKit
import XCTest
@testable import Memory

/// Раунд 32: жесты в редакторе стикеров, правка заставки группы, фото и
/// гифки в комментариях, фото в записях без обрезки. Те же проверки, что
/// Round32Test на Android.
final class Round32Tests: XCTestCase {
    private var clock = TestClock(Date(timeIntervalSince1970: 1_800_000_000))

    override func setUp() {
        super.setUp()
        L10n.shared.setLanguage(.ru)
        L10n.shared.systemLanguage = "ru"
        clock = TestClock(Date(timeIntervalSince1970: 1_800_000_000))
    }

    private func near(_ a: CGFloat, _ b: CGFloat, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(a, b, accuracy: 1e-4, file: file, line: line)
    }

    // MARK: Стикеры: щипок и сдвиг

    func testStickerPinchKeepsPointUnderFingers() {
        let p = PhotoParts()
        let centered = StickerGesture.apply(p, panX: 0, panY: 0, zoom: 2, cx: 0.5, cy: 0.5, minZoom: StickerGesture.photoMin, maxZoom: StickerGesture.photoMax)
        near(centered.zoom, 2)
        near(centered.dx, 0)
        near(centered.dy, 0)
        // Вокруг правого края: фото уезжает влево, точка под пальцами стоит
        let edge = StickerGesture.apply(p, panX: 0, panY: 0, zoom: 2, cx: 1, cy: 0.5, minZoom: 1, maxZoom: 4)
        near(edge.dx, -0.5)
        near(StickerGesture.apply(p, panX: 0, panY: 0, zoom: 10, cx: 0.5, cy: 0.5, minZoom: 1, maxZoom: 4).zoom, 4)
        near(StickerGesture.apply(p, panX: 0, panY: 0, zoom: 0.1, cx: 0.5, cy: 0.5, minZoom: 1, maxZoom: 4).zoom, 1)
        let far = StickerGesture.apply(p, panX: 5, panY: -5, zoom: 1, cx: 0.5, cy: 0.5, minZoom: 1, maxZoom: 4)
        near(far.dx, 1)
        near(far.dy, -1)
    }

    func testCutoutFitsInsideSquare() {
        // Вырезка целиком в квадрате, по середине; меньше — поля прозрачные
        let r = StickerArt.placedRect(CGSize(width: 200, height: 100), PhotoParts(), 512)
        near(r.width, 512)
        near(r.height, 256)
        near(r.minY, 128)
        var small = PhotoParts()
        small.zoom = 0.5
        near(StickerArt.placedRect(CGSize(width: 200, height: 100), small, 512).width, 256)
    }

    // MARK: Заставка группы: кадр, поворот, цвет

    func testCoverCropCoversFrame() {
        let size = CGSize(width: 4000, height: 3000)
        let box = PhotoTunes.crop(size, aspect: 16 / 9, PhotoTune())
        near(box.width, 4000)
        near(box.height, 2250)
        near(box.left, 0)
        near(box.top, 375)
        var up = PhotoTune()
        up.panY = 10
        near(PhotoTunes.crop(size, aspect: 16 / 9, up).top, 0)
        var zoomed = PhotoTune()
        zoomed.zoom = 2
        let z = PhotoTunes.crop(size, aspect: 16 / 9, zoomed)
        near(z.width, 2000)
        near(z.height, 1125)
    }

    func testCoverGestureAndRotate() {
        let size = CGSize(width: 4000, height: 3000)
        let t = PhotoTunes.gesture(size, aspect: 16 / 9, PhotoTune(), panX: 0, panY: 0, zoom: 3, cx: 0, cy: 0)
        near(t.zoom, 3)
        near(PhotoTunes.gesture(size, aspect: 16 / 9, t, panX: 0, panY: 0, zoom: 100, cx: 0, cy: 0).zoom, PhotoTunes.maxZoom)
        near(PhotoTunes.gesture(size, aspect: 16 / 9, t, panX: 0, panY: 0, zoom: 0.01, cx: 0, cy: 0).zoom, 1)
        let r = PhotoTunes.rotate(t)
        XCTAssertEqual(90, r.rotation)
        near(r.zoom, 1)
        XCTAssertEqual(0, (1...3).reduce(r) { acc, _ in PhotoTunes.rotate(acc) }.rotation)
        XCTAssertEqual(CGSize(width: 3000, height: 4000), PhotoTunes.rotatedSize(size, 90))
        XCTAssertTrue(PhotoTune().untouched)
    }

    func testCoverColorMatrix() {
        XCTAssertEqual(ColorMatrix.identity, PhotoTunes.matrix(PhotoTune()))
        var bright = PhotoTune()
        bright.bright = 0.5
        XCTAssertGreaterThan(PhotoTunes.matrix(bright)[3], 0)
    }

    func testCoverRenderHasFrameShape() {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: 400, height: 300), format: format).image { ctx in
            UIColor.red.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 400, height: 300))
        }
        let out = PhotoTunes.render(image, PhotoTune(), aspect: 16 / 9, maxWidth: 200)
        XCTAssertEqual(200, out.size.width * out.scale, accuracy: 1)
        XCTAssertEqual(113, out.size.height * out.scale, accuracy: 1)
    }

    // MARK: Фото в записях: рамка по форме снимка

    func testPostFrameFollowsPhotoShape() {
        near(MediaShape.frame(CGSize(width: 1600, height: 900)), 1600 / 900)
        near(MediaShape.frame(CGSize(width: 1000, height: 3000)), 0.8)
        near(MediaShape.frame(CGSize(width: 4000, height: 1000)), 1.91)
        near(MediaShape.frame(nil), 1)
    }

    // MARK: Комментарии с фото и гифками

    private let photo = Attachment(id: "p1", kind: .photo, fileName: "p1.jpg")
    private let gif = Attachment(id: "g1", kind: .photo, fileName: "g1.gif")

    func testCommentMediaSurvivesCodec() {
        let codec = ApiCodec(me: Demo.me)
        var c = Comment(id: 7, author: Demo.me, text: "смотри")
        c.media = [photo, gif]
        let back = codec.commentOf(codec.commentJson(c))
        XCTAssertEqual(["p1", "g1"], back?.media.map(\.id))
        XCTAssertEqual(true, back?.media.last?.isGif)
        // Старые сохранения без media — пустой список
        var old = codec.commentJson(c)
        old.removeValue(forKey: "media")
        XCTAssertEqual(true, codec.commentOf(old)?.media.isEmpty)
        // В JSON-сохранении приложения — тоже
        let saved = try? JSONDecoder().decode(Comment.self, from: JSONEncoder().encode(c))
        XCTAssertEqual(2, saved?.media.count)
    }

    func testCommentWithMediaGoesThroughOutbox() {
        let net = Net.demo(clock: { 1_000 }, me: { Demo.me })
        var c = Comment(id: 42, author: Demo.me, text: "")
        c.media = [photo, gif]
        let key = net.queueComment(10_000_005, c)
        let op = net.outbox.get(key)
        XCTAssertEqual(.createComment, op?.kind)
        XCTAssertEqual(42, op?.target)
        // Фото и гифка — в загрузки, следом комментарий
        XCTAssertEqual(2, net.uploads.all().filter { $0.owner == key }.count)
        let body = net.api.commentBody(c)
        XCTAssertEqual(2, (body["media"] as? [Any])?.count)
        // Удалили, пока не ушёл, — ни очереди, ни загрузок
        net.discard(key)
        XCTAssertNil(net.outbox.get(key))
        XCTAssertEqual(0, net.uploads.all().filter { $0.owner == key }.count)
    }

    func testCommentWithMediaShowsAtOnce() {
        let clock = self.clock
        let model = AppModel(clock: { clock.now }, demoReplies: false)
        guard let post = model.state.posts.first else { return XCTFail("нет записей") }
        let before = post.comments
        let five = [photo, gif, Attachment(id: "p2", kind: .photo, fileName: "p2.jpg"),
                    Attachment(id: "p3", kind: .photo, fileName: "p3.jpg"), Attachment(id: "p4", kind: .photo, fileName: "p4.jpg")]
        model.addComment(post.id, "", media: five)
        let after = model.state.findPost(post.id)
        XCTAssertEqual(before + 1, after?.comments)
        // Не больше четырёх
        XCTAssertEqual(4, after?.commentList.last?.media.count)
        // Без текста и без файлов — не комментарий
        model.addComment(post.id, "  ")
        XCTAssertEqual(before + 1, model.state.findPost(post.id)?.comments)
    }
}

/// Светлая тема «Рассветная туманность»: главные кнопки днём — сочный
/// градиент с белым текстом; ночью всё как было. Как Round33Test на Android.
final class Round33Tests: XCTestCase {
    private func luminance(_ c: RGB) -> Double {
        func ch(_ v: Double) -> Double { v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b)
    }

    private func contrast(_ a: RGB, _ b: RGB) -> Double {
        let (x, y) = (luminance(a), luminance(b))
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }

    func testDawnButtonsAreReadable() {
        let p = Palette.light
        XCTAssertGreaterThanOrEqual(contrast(p.onAccent, p.accentA), 4.5)
        XCTAssertGreaterThanOrEqual(contrast(p.onAccent, p.accentB), 4.5)
        XCTAssertEqual(RGB(0xFFFFFF), p.onAccent)
    }

    func testNightButtonsUnchanged() {
        let p = Palette.dark
        XCTAssertEqual(p.orchid, p.accentA)
        XCTAssertEqual(p.ocean, p.accentB)
        XCTAssertEqual(p.ink, p.onAccent)
    }

    func testDawnTextReadsOnBackground() {
        let p = Palette.light
        XCTAssertGreaterThanOrEqual(contrast(p.ink, p.night), 7)
        XCTAssertGreaterThanOrEqual(contrast(p.mist, p.night), 4.5)
    }

    func testGroupMonogram() {
        XCTAssertEqual("Н", GroupMonogram.letter("ночное небо"))
        XCTAssertEqual("3", GroupMonogram.letter("«3 дня в горах»"))
        XCTAssertEqual("·", GroupMonogram.letter("…"))
        XCTAssertEqual(GroupMonogram.colors(1).0, GroupMonogram.colors(7).0)
        XCTAssertNotEqual(GroupMonogram.colors(1).0, GroupMonogram.colors(2).0)
        _ = GroupMonogram.colors(-5)
    }
}
