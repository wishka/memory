import Foundation

/// «Капсула встречи»: послание другу, запечатанное до следующей встречи.
/// Открывается, когда встреча подтверждена — друг подтвердил «были вместе»
/// в чек-ине. Пока запечатана, получатель видит только, от кого она; текст —
/// после встречи. text == nil — запечатана и не моя. То же — Capsules.kt.
struct MeetingCapsule: Identifiable, Equatable, Codable {
    var id: Int64
    var fromId: Int
    var toId: Int
    var createdAt: Date
    var openedAt: Date? = nil
    var text: String? = nil
    /// Создана на телефоне и ещё не дошла до сервера.
    var pending: Bool = false

    var sealed: Bool { openedAt == nil }

    /// С кем эта капсула (не я).
    func peer(_ meId: Int) -> Int { fromId == meId ? toId : fromId }
}

enum Capsules {
    static let maxText = 2_000
    /// Запечатанных одному человеку — не больше (как на сервере).
    static let maxSealed = 10

    /// Встреча подтверждена: открыть запечатанные между мной и другом.
    static func open(_ list: [MeetingCapsule], meId: Int, friendId: Int, now: Date) -> (list: [MeetingCapsule], opened: Int) {
        var opened = 0
        let next = list.map { c -> MeetingCapsule in
            guard c.sealed, c.peer(meId) == friendId, c.fromId == meId || c.toId == meId else { return c }
            opened += 1
            var x = c
            x.openedAt = now
            return x
        }
        return (next, opened)
    }

    static func canSeal(_ list: [MeetingCapsule], meId: Int, friendId: Int) -> Bool {
        list.filter { $0.sealed && $0.fromId == meId && $0.toId == friendId }.count < maxSealed
    }

    /// Сервер прислал список: какие открылись (были запечатаны у меня).
    static func newlyOpened(before: [MeetingCapsule], after: [MeetingCapsule]) -> [MeetingCapsule] {
        let wasSealed = Set(before.filter(\.sealed).map(\.id))
        return after.filter { !$0.sealed && wasSealed.contains($0.id) }
    }
}
