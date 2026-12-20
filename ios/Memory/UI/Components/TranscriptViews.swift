import SwiftUI

/// Расшифровки для пузырей и просмотра видео: что уже есть и как запустить.
struct TranscriptActions {
    var transcripts: [String: String]
    var working: [String: TranscriptState]
    var available: Bool
    var onTranscribe: (Attachment) -> Void
    var onRetry: (Attachment) -> Void

    func state(of a: Attachment) -> TranscriptState? {
        let key = Transcripts.key(a)
        if let text = transcripts[key] { return .done(text) }
        return working[key]
    }
}

private struct TranscriptActionsKey: EnvironmentKey {
    static let defaultValue: TranscriptActions? = nil
}

extension EnvironmentValues {
    /// Расшифровки голосовых и видео; nil — превью и тесты: кнопки нет.
    var transcripts: TranscriptActions? {
        get { self[TranscriptActionsKey.self] }
        set { self[TranscriptActionsKey.self] = newValue }
    }
}

/// Под голосовым или видео: «Aa Текст» — расшифровать на телефоне; готовый
/// текст разворачивается и сворачивается. onDark — на тёмном фоне просмотра.
struct TranscriptLine: View {
    let attachment: Attachment
    var onDark = false
    @Environment(\.transcripts) private var actions
    @State private var open = true

    var body: some View {
        if let actions, Transcripts.eligible(attachment) {
            let st = actions.state(of: attachment)
            if st != nil || actions.available {
                content(actions, st)
                    .frame(maxWidth: 300, alignment: .leading)
            }
        }
    }

    private var ink: Color { onDark ? .white : Palette.ink }
    private var mist: Color { onDark ? .white.opacity(0.7) : Palette.mist }

    @ViewBuilder
    private func content(_ actions: TranscriptActions, _ st: TranscriptState?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            switch st {
            case .none:
                chip("Aa  " + t("Текст")) { actions.onTranscribe(attachment) }
            case .working(let p):
                Text(p > 0 ? tf("Расшифровываем… %s%", Int(p * 100)) : t("Расшифровываем…")).textStyle(.label, mist)
                ProgressView(value: p).tint(Palette.lilac).frame(maxWidth: 200)
            case .done(let text):
                chip("Aa  " + (open ? t("Скрыть текст") : t("Текст"))) { open.toggle() }
                if open {
                    Text(Transcripts.shown(text)).textStyle(.bodySmall, text.isEmpty ? mist : ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
            case .failed(let reason):
                HStack(spacing: 8) {
                    Text(reason).textStyle(.label, Palette.pearlPink)
                        .fixedSize(horizontal: false, vertical: true)
                    chip(t("Ещё раз")) { actions.onRetry(attachment) }
                }
            }
        }
    }

    private func chip(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).textStyle(.label, mist)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(mist.opacity(0.12), in: Capsule())
        }
        .buttonStyle(.plain)
    }
}
