import SwiftUI
import UIKit

/// Фото, которое правим; Identifiable — для fullScreenCover(item:).
struct TuneSource: Identifiable {
    let id = UUID()
    let image: UIImage
}

/// Редактор фото во весь экран: кадр нужной формы (двигать пальцем,
/// увеличивать щипком), поворот, фильтры и цвет. «Готово» сохраняет JPEG в
/// папку вложений и отдаёт вложение; «Отмена» — nil. Как PhotoTuneEditor на Android.
struct PhotoTuneEditor: View {
    let image: UIImage
    /// Форма кадра: ширина / высота (заставка группы — 16 : 9).
    let aspect: CGFloat
    let title: String
    var maxWidth: CGFloat = 1920
    let onDone: (Attachment?) -> Void

    private enum Tab: String, CaseIterable {
        case frame = "Кадр"
        case filters = "Фильтры"
        case color = "Цвет"
    }

    @State private var tune = PhotoTune()
    @State private var tab: Tab = .frame
    @State private var saving = false
    /// Небольшая копия, повёрнутая, — для живого предпросмотра.
    @State private var small: UIImage?
    @State private var smallRotation: Int?
    /// Та же копия с цветом — пересчитывается, когда двигают ползунки.
    @State private var colored: UIImage?
    // Жест: с чего начали, щипок, сдвиг
    @State private var gestureBase: PhotoTune?
    @State private var pinchScale: CGFloat = 1
    @State private var pinchAt: CGPoint = .zero
    @State private var dragShift: CGSize = .zero
    @State private var dragOrigin: CGSize = .zero
    @State private var pinching = false
    @State private var panning = false

    /// Размер фото после поворота — по нему считается кадр.
    private var turnedSize: CGSize { PhotoTunes.rotatedSize(image.size, tune.rotation) }

    /// Что считать заново при смене цвета.
    private struct ColorKey: Equatable {
        let rotation: Int
        let matrix: [Double]
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                GhostButton(title: t("Отмена")) { onDone(nil) }
                Spacer()
                Text(title).textStyle(.headline)
                Spacer()
                GlowButton(title: t("Готово"), enabled: !saving) { save() }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)

            Spacer(minLength: 0)
            frameView
                .padding(.horizontal, 16)
            Spacer(minLength: 0)

            HStack(spacing: 8) {
                ForEach(Tab.allCases, id: \.self) { tb in
                    Chip(text: t(tb.rawValue), active: tab == tb) { tab = tb }
                }
            }
            .padding(.vertical, 10)
            tools
                .frame(minHeight: 150, alignment: .top)
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
        }
        .background(Palette.void.ignoresSafeArea())
        .task(id: ColorKey(rotation: tune.rotation, matrix: PhotoTunes.matrix(tune))) { await refreshPreview() }
    }

    /// Предпросмотр: повёрнутая копия ~1200 px, цвет — в фоне.
    private func refreshPreview() async {
        let (source, rotation, m) = (image, tune.rotation, PhotoTunes.matrix(tune))
        if small == nil || smallRotation != rotation {
            let turned = await Task.detached(priority: .userInitiated) {
                PhotoTunes.rotated(PhotoTunes.downscaled(source, maxSide: 1200), rotation)
            }.value
            if Task.isCancelled { return }
            small = turned
            smallRotation = rotation
            colored = nil
        }
        guard let base = small else { return }
        try? await Task.sleep(nanoseconds: 20_000_000)
        if Task.isCancelled { return }
        let done = await Task.detached(priority: .userInitiated) { PhotoTunes.colored(base, m) }.value
        if !Task.isCancelled { colored = done }
    }

    private var frameView: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = width / aspect
            let size = turnedSize
            let s = PhotoTunes.scale(size, aspect: aspect, zoom: tune.zoom) * width
            ZStack {
                if smallRotation == tune.rotation, let shown = colored ?? small {
                    Image(uiImage: shown)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: size.width * s, height: size.height * s)
                        .offset(x: tune.panX * width, y: tune.panY * width)
                }
                // Сетка третей — помогает поставить кадр
                Path { p in
                    for i in 1...2 {
                        let x = width * CGFloat(i) / 3
                        let y = height * CGFloat(i) / 3
                        p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: height))
                        p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: width, y: y))
                    }
                }
                .stroke(Color.white.opacity(gestureBase != nil ? 0.35 : 0.12), lineWidth: 0.7)
                .allowsHitTesting(false)
            }
            .frame(width: width, height: height)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Palette.line, lineWidth: 1))
            .contentShape(Rectangle())
            .gesture(
                SimultaneousGesture(
                    MagnifyGesture()
                        .onChanged { v in
                            pinching = true
                            pinchScale = v.magnification
                            pinchAt = CGPoint(x: v.startLocation.x / width - 0.5, y: (v.startLocation.y - height / 2) / width)
                            moveLive()
                        }
                        .onEnded { _ in
                            pinching = false
                            finishMove()
                        },
                    DragGesture(minimumDistance: 0)
                        .onChanged { v in
                            panning = true
                            dragShift = CGSize(width: v.translation.width / width, height: v.translation.height / width)
                            moveLive()
                        }
                        .onEnded { _ in
                            panning = false
                            finishMove()
                        }
                )
            )
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .aspectRatio(aspect, contentMode: .fit)
    }

    private func moveLive() {
        if gestureBase == nil { gestureBase = tune }
        guard let base = gestureBase else { return }
        tune = PhotoTunes.gesture(
            turnedSize, aspect: aspect, base,
            panX: dragShift.width - dragOrigin.width, panY: dragShift.height - dragOrigin.height,
            zoom: pinchScale, cx: pinchAt.x, cy: pinchAt.y
        )
    }

    private func finishMove() {
        if pinching || panning {
            gestureBase = tune
            pinchScale = 1
            dragOrigin = dragShift
        } else {
            gestureBase = nil
            pinchScale = 1
            dragShift = .zero
            dragOrigin = .zero
        }
    }

    @ViewBuilder
    private var tools: some View {
        switch tab {
        case .frame:
            VStack(spacing: 12) {
                Text(t("Двигайте фото пальцем, двумя пальцами — увеличить"))
                    .textStyle(.bodySmall, Palette.mist)
                HStack(spacing: 10) {
                    GhostButton(title: t("Повернуть")) { tune = PhotoTunes.rotate(tune) }
                    GhostButton(title: t("Сбросить")) { tune = PhotoTune() }
                }
            }
            .frame(maxWidth: .infinity)
        case .filters:
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(VideoFilter.allCases, id: \.self) { f in
                        Chip(text: f.title, active: tune.filter == f) { tune.filter = f }
                    }
                }
            }
        case .color:
            VStack(spacing: 6) {
                slider(t("Яркость"), $tune.bright)
                slider(t("Контраст"), $tune.contrast)
                slider(t("Насыщенность"), $tune.saturation)
                slider(t("Тепло"), $tune.warmth)
            }
        }
    }

    private func slider(_ label: String, _ value: Binding<Double>) -> some View {
        HStack(spacing: 10) {
            Text(label).textStyle(.bodySmall, Palette.mist).frame(width: 110, alignment: .leading)
            Slider(value: value, in: -1...1).tint(Palette.lilac)
            Text(String(format: "%+d", Int((value.wrappedValue * 100).rounded())))
                .textStyle(.bodySmall, Palette.mist)
                .frame(width: 40, alignment: .trailing)
        }
    }

    /// Готовое фото — в фоне; JPEG в папку вложений.
    private func save() {
        saving = true
        let (source, tune, aspect, maxWidth) = (image, tune, aspect, maxWidth)
        Task {
            let data = await Task.detached(priority: .userInitiated) {
                PhotoTunes.render(source, tune, aspect: aspect, maxWidth: maxWidth).jpegData(compressionQuality: 0.9)
            }.value
            saving = false
            onDone(data.flatMap { MediaFiles.save($0, kind: .photo, ext: "jpg") })
        }
    }
}
