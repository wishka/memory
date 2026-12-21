import CoreImage
import UIKit

/// Правка фото перед тем, как поставить его (заставка группы): кадр нужной
/// формы (сдвиг пальцем, щипок), поворот на 90°, фильтр и ползунки яркости,
/// контраста, насыщенности и тепла. Фильтры — те же, что у видео (VideoFilter).
/// Те же расчёты, что PhotoTunes на Android; их проверяют тесты.
struct PhotoTune: Equatable {
    /// Поворот по часовой: 0, 90, 180, 270.
    var rotation = 0
    var filter: VideoFilter = .none
    /// Ползунки −1…1.
    var bright: Double = 0
    var contrast: Double = 0
    var saturation: Double = 0
    var warmth: Double = 0
    /// Масштаб кадра: 1 — фото закрывает кадр целиком.
    var zoom: CGFloat = 1
    /// Сдвиг середины фото от середины кадра, в ширинах кадра.
    var panX: CGFloat = 0
    var panY: CGFloat = 0

    var untouched: Bool { self == PhotoTune() }
}

/// Кусок исходного (уже повёрнутого) фото, который попадёт в кадр: в пикселях.
struct CropBox: Equatable {
    let left: CGFloat
    let top: CGFloat
    let width: CGFloat
    let height: CGFloat
}

enum PhotoTunes {
    static let maxZoom: CGFloat = 5

    static func rotate(_ t: PhotoTune) -> PhotoTune {
        var out = t
        out.rotation = (t.rotation + 90) % 360
        out.zoom = 1
        out.panX = 0
        out.panY = 0
        return out
    }

    /// Размер фото после поворота.
    static func rotatedSize(_ size: CGSize, _ rotation: Int) -> CGSize {
        rotation % 180 == 0 ? size : CGSize(width: size.height, height: size.width)
    }

    /// Масштаб «пиксель фото → ширина кадра»: при zoom = 1 фото закрывает кадр целиком.
    static func scale(_ size: CGSize, aspect: CGFloat, zoom: CGFloat) -> CGFloat {
        max(1 / max(1, size.width), (1 / aspect) / max(1, size.height)) * zoom
    }

    /// Сдвиг не даёт открыть пустоту по краям кадра.
    static func clampPan(_ size: CGSize, aspect: CGFloat, _ t: PhotoTune) -> PhotoTune {
        let s = scale(size, aspect: aspect, zoom: t.zoom)
        let maxX = max(0, (size.width * s - 1) / 2)
        let maxY = max(0, (size.height * s - 1 / aspect) / 2)
        var out = t
        out.panX = min(maxX, max(-maxX, t.panX))
        out.panY = min(maxY, max(-maxY, t.panY))
        return out
    }

    /// Жест от его начала (base): сдвиг в ширинах кадра и щипок вокруг
    /// пальцев (cx, cy — от середины кадра, в ширинах кадра).
    static func gesture(_ size: CGSize, aspect: CGFloat, _ base: PhotoTune, panX: CGFloat, panY: CGFloat, zoom: CGFloat, cx: CGFloat, cy: CGFloat) -> PhotoTune {
        let z = min(maxZoom, max(1, base.zoom * zoom))
        let k = z / base.zoom
        var moved = base
        moved.zoom = z
        moved.panX = cx + (base.panX - cx) * k + panX
        moved.panY = cy + (base.panY - cy) * k + panY
        return clampPan(size, aspect: aspect, moved)
    }

    /// Что из (повёрнутого) фото войдёт в кадр.
    static func crop(_ size: CGSize, aspect: CGFloat, _ t: PhotoTune) -> CropBox {
        let c = clampPan(size, aspect: aspect, t)
        let s = scale(size, aspect: aspect, zoom: c.zoom)
        let cw = min(1 / s, size.width)
        let ch = min(1 / aspect / s, size.height)
        let left = ((size.width * s - 1) / 2 - c.panX) / s
        let top = ((size.height * s - 1 / aspect) / 2 - c.panY) / s
        return CropBox(
            left: min(max(0, left), size.width - cw), top: min(max(0, top), size.height - ch),
            width: cw, height: ch
        )
    }

    /// Цвет: фильтр, потом ползунки. Матрица 3 × 4, как у видео.
    static func matrix(_ t: PhotoTune) -> [Double] {
        ColorMatrix.then(ColorMatrix.adjust(t.bright, t.contrast, t.saturation, t.warmth), t.filter.matrix)
    }

    /// Фото, повёрнутое и «прямое» (без EXIF-поворота).
    static func rotated(_ image: UIImage, _ rotation: Int) -> UIImage {
        let size = rotatedSize(image.size, rotation)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            let cg = ctx.cgContext
            cg.translateBy(x: size.width / 2, y: size.height / 2)
            cg.rotate(by: CGFloat(rotation) * .pi / 180)
            image.draw(in: CGRect(x: -image.size.width / 2, y: -image.size.height / 2, width: image.size.width, height: image.size.height))
        }
    }

    /// Копия поменьше — для живого предпросмотра.
    static func downscaled(_ image: UIImage, maxSide: CGFloat) -> UIImage {
        let side = max(image.size.width, image.size.height)
        let k = side > maxSide ? maxSide / side : 1
        let size = CGSize(width: (image.size.width * k).rounded(), height: (image.size.height * k).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
    }

    private static let context = CIContext()

    /// Цвет по матрице (фильтр и ползунки); без правок — то же фото.
    static func colored(_ image: UIImage, _ m: [Double]) -> UIImage {
        if m == ColorMatrix.identity { return image }
        guard let ci = CIImage(image: image) else { return image }
        let out = VideoExporter.applyColor(ci, m)
        guard let cg = context.createCGImage(out, from: ci.extent) else { return image }
        return UIImage(cgImage: cg)
    }

    /// Готовое фото: кадр и цвет; ширина — не больше maxWidth.
    static func render(_ source: UIImage, _ t: PhotoTune, aspect: CGFloat, maxWidth: CGFloat) -> UIImage {
        let turned = rotated(source, t.rotation)
        let box = crop(turned.size, aspect: aspect, t)
        let outW = max(1, min(box.width, maxWidth).rounded())
        let outH = max(1, (outW / aspect).rounded())
        let k = outW / box.width
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let framed = UIGraphicsImageRenderer(size: CGSize(width: outW, height: outH), format: format).image { _ in
            turned.draw(in: CGRect(x: -box.left * k, y: -box.top * k, width: turned.size.width * k, height: turned.size.height * k))
        }
        return colored(framed, matrix(t))
    }
}

/// Форма рамки фото в записи: по самому снимку, но не уже 4:5 и не шире
/// 1.91:1 (как в Instagram). Снимок другой формы входит в рамку целиком —
/// без обрезки. Пока размер неизвестен — квадрат.
enum MediaShape {
    static let tallest: CGFloat = 0.8
    static let widest: CGFloat = 1.91

    static func frame(_ size: CGSize?) -> CGFloat {
        guard let size, size.width > 0, size.height > 0 else { return 1 }
        return min(widest, max(tallest, size.width / size.height))
    }
}
