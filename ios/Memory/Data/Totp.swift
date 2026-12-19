import CryptoKit
import Foundation

/// Коды двухфакторного входа — TOTP (RFC 6238): 6 цифр, новые каждые 30
/// секунд, HMAC-SHA1, как в Google Authenticator и «Паролях». Тот же
/// алгоритм — на сервере (server/Crypto.kt) и на Android (Totp.kt); здесь он
/// нужен демо-серверу и тестам.
enum Totp {
    static let stepMs: Int64 = 30_000
    private static let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ234567")

    static func base32(_ bytes: [UInt8]) -> String {
        var out = ""
        var buffer = 0
        var bits = 0
        for b in bytes {
            buffer = ((buffer << 8) | Int(b)) & 0xFFFF
            bits += 8
            while bits >= 5 {
                out.append(alphabet[(buffer >> (bits - 5)) & 31])
                bits -= 5
            }
        }
        if bits > 0 { out.append(alphabet[(buffer << (5 - bits)) & 31]) }
        return out
    }

    /// nil — не base32. Пробелы, дефисы и регистр не важны.
    static func base32Decode(_ text: String) -> [UInt8]? {
        var out: [UInt8] = []
        var buffer = 0
        var bits = 0
        for ch in text.uppercased() where ch != " " && ch != "-" && ch != "=" {
            guard let v = alphabet.firstIndex(of: ch) else { return nil }
            buffer = ((buffer << 5) | v) & 0xFFFF
            bits += 5
            if bits >= 8 {
                out.append(UInt8((buffer >> (bits - 8)) & 0xFF))
                bits -= 8
            }
        }
        return out
    }

    static func randomBytes(_ n: Int) -> [UInt8] {
        var g = SystemRandomNumberGenerator()
        return (0..<n).map { _ in UInt8.random(in: 0...255, using: &g) }
    }

    static func newSecret() -> String { base32(randomBytes(20)) }

    static func code(_ secret: String, atMs: Int64) -> String {
        code(key: base32Decode(secret) ?? [], step: atMs / stepMs)
    }

    static func code(key: [UInt8], step: Int64) -> String {
        var counter = UInt64(bitPattern: step).bigEndian
        let message = withUnsafeBytes(of: &counter) { Data($0) }
        let mac = HMAC<Insecure.SHA1>.authenticationCode(for: message, using: SymmetricKey(data: Data(key.isEmpty ? [0] : key)))
        let h = Array(mac)
        let o = Int(h[h.count - 1] & 0x0F)
        let n = (Int(h[o] & 0x7F) << 24) | (Int(h[o + 1]) << 16) | (Int(h[o + 2]) << 8) | Int(h[o + 3])
        return String(format: "%06ld", n % 1_000_000)
    }

    /// Подходит ли код (текущее окно и соседние); ответ — шаг, nil — нет или уже был.
    static func check(_ code: String, secret: String, nowMs: Int64, lastStep: Int64 = 0) -> Int64? {
        let digits = code.filter(\.isNumber)
        guard digits.count == 6, let key = base32Decode(secret) else { return nil }
        let now = nowMs / stepMs
        return ((now - 1)...(now + 1)).first { $0 > lastStep && Self.code(key: key, step: $0) == digits }
    }

    /// «abcd-efgh» — резервный код.
    static func recoveryCode() -> String {
        let s = base32(randomBytes(5)).lowercased()
        return String(s.prefix(4)) + "-" + String(s.suffix(4))
    }

    /// Секрет для показа: группы по 4 знака — так проще переписать вручную.
    static func grouped(_ secret: String) -> String {
        stride(from: 0, to: secret.count, by: 4).map { i -> String in
            let a = secret.index(secret.startIndex, offsetBy: i)
            let b = secret.index(a, offsetBy: min(4, secret.count - i))
            return String(secret[a..<b])
        }.joined(separator: " ")
    }
}
