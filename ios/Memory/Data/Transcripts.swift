import AVFoundation
import Foundation
import Speech

/// Расшифровка голосовых и видео в текст — на самом iPhone: звук никуда
/// не уходит, поэтому работает и в секретных переписках. Готовый текст
/// запоминается (по вложению) и показывается под пузырём. Как Transcripts.kt.
enum TranscriptState: Equatable {
    /// Идёт расшифровка; progress 0…1 — если известен.
    case working(Double)
    case done(String)
    case failed(String)
}

/// Почему не вышло — словами для человека.
struct TranscriptError: Error, Equatable {
    let reason: String
}

/// Распознавание речи из файла (на iPhone — SpeechToText, в тестах — подмена).
protocol SpeechEngine: AnyObject {
    /// Можно ли расшифровывать на этом телефоне вообще.
    var available: Bool { get }
    /// Текст из звука файла; language — «ru-RU». Ошибка — TranscriptError.
    func transcribe(_ url: URL, language: String, onProgress: @escaping (Double) -> Void) async throws -> String
}

enum Transcripts {
    /// Дольше не расшифровываем: распознавание на телефоне медленное и греет его.
    static let maxMs: Int64 = 10 * 60_000

    /// Ключ вложения: id, а у старых без id — имя файла.
    static func key(_ a: Attachment) -> String { a.id.isEmpty ? a.fileName : a.id }

    /// Что можно расшифровать: голосовое и видео (не гифка, не стикер).
    static func eligible(_ a: Attachment) -> Bool { (a.voice || (a.kind == .video && !a.isGif)) && !a.sticker }

    static func tooLong(_ a: Attachment) -> Bool { (a.durationMs ?? 0) > maxMs }

    /// Куски распознавания — в текст: без лишних пробелов, каждый с заглавной.
    static func join(_ segments: [String]) -> String {
        segments.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .map { $0.prefix(1).uppercased() + $0.dropFirst() }
            .joined(separator: " ")
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
    }

    /// Пусто — речи не нашлось.
    static func shown(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? t("Речи не слышно") : text
    }
}

/// Распознавание на устройстве (SFSpeechRecognizer, requiresOnDeviceRecognition):
/// видео сначала превращается в звук (.m4a), затем — в текст.
final class SpeechToText: SpeechEngine {
    var available: Bool {
        SFSpeechRecognizer.authorizationStatus() != .denied && SFSpeechRecognizer.authorizationStatus() != .restricted
            && (SFSpeechRecognizer()?.supportsOnDeviceRecognition ?? false)
    }

    func transcribe(_ url: URL, language: String, onProgress: @escaping (Double) -> Void) async throws -> String {
        guard await Self.authorize() else {
            throw TranscriptError(reason: t("Разрешите распознавание речи в Настройках → Memory"))
        }
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: language)) else {
            throw TranscriptError(reason: t("Этот язык телефон пока не распознаёт"))
        }
        guard recognizer.supportsOnDeviceRecognition else {
            throw TranscriptError(reason: t("Этот язык телефон пока не распознаёт без интернета"))
        }
        let asset = AVURLAsset(url: url)
        let duration = (try? await asset.load(.duration)).map { CMTimeGetSeconds($0) } ?? 0
        if duration * 1000 > Double(Transcripts.maxMs) {
            throw TranscriptError(reason: t("Длиннее 10 минут — такое не расшифровываем"))
        }
        // Видео — сначала звук: распознавание читает звуковые файлы
        let audio = try await Self.audioOnly(url, asset: asset)
        defer { if audio != url { try? FileManager.default.removeItem(at: audio) } }
        let request = SFSpeechURLRecognitionRequest(url: audio)
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = true
        request.addsPunctuation = true
        return try await withCheckedThrowingContinuation { cont in
            var finished = false
            var task: SFSpeechRecognitionTask?
            task = recognizer.recognitionTask(with: request) { result, error in
                if finished { return }
                if let result {
                    if duration > 0, let last = result.bestTranscription.segments.last {
                        onProgress(min(1, (last.timestamp + last.duration) / duration))
                    }
                    if result.isFinal {
                        finished = true
                        cont.resume(returning: Transcripts.join([result.bestTranscription.formattedString]))
                    }
                } else if let error {
                    finished = true
                    let code = (error as NSError).code
                    // 1110 — речи не нашлось: это не ошибка, а пустой текст
                    if code == 1110 { cont.resume(returning: "") } else {
                        cont.resume(throwing: TranscriptError(reason: t("Не получилось расшифровать")))
                    }
                }
            }
            _ = task
        }
    }

    private static func authorize() async -> Bool {
        switch SFSpeechRecognizer.authorizationStatus() {
        case .authorized: return true
        case .denied, .restricted: return false
        default:
            return await withCheckedContinuation { cont in
                SFSpeechRecognizer.requestAuthorization { cont.resume(returning: $0 == .authorized) }
            }
        }
    }

    /// Звуковая дорожка видео — во временный .m4a; голосовое — как есть.
    private static func audioOnly(_ url: URL, asset: AVURLAsset) async throws -> URL {
        let videoTracks = (try? await asset.loadTracks(withMediaType: .video)) ?? []
        if videoTracks.isEmpty { return url }
        let audioTracks = (try? await asset.loadTracks(withMediaType: .audio)) ?? []
        guard !audioTracks.isEmpty else { throw TranscriptError(reason: t("В файле нет звука")) }
        guard let export = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A) else {
            throw TranscriptError(reason: t("Не получилось расшифровать"))
        }
        let out = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".m4a")
        export.outputURL = out
        export.outputFileType = .m4a
        await export.export()
        guard export.status == .completed else { throw TranscriptError(reason: t("Не получилось расшифровать")) }
        return out
    }
}
