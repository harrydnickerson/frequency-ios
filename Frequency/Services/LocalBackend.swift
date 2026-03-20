import Foundation

/// In-memory backend — drop-in replacement for Firestore until Firebase is wired up.
/// Swap this file out tomorrow and update RoomService to use Firestore.
@MainActor
final class LocalBackend {
    static let shared = LocalBackend()
    private init() {}

    private var rooms: [String: Room] = [:]
    private var listeners: [String: [UUID: (Room) -> Void]] = [:]

    // MARK: - CRUD

    func setRoom(_ room: Room) {
        rooms[room.code] = room
        listeners[room.code]?.values.forEach { $0(room) }
    }

    func getRoom(_ code: String) throws -> Room {
        guard let room = rooms[code] else { throw FreqError.roomNotFound }
        return room
    }

    // MARK: - Subscription

    /// Returns a cancellation token (call remove() to unsubscribe)
    func subscribe(code: String, listener: @escaping (Room) -> Void) -> ListenerToken {
        let id = UUID()
        if listeners[code] == nil { listeners[code] = [:] }
        listeners[code]![id] = listener
        if let room = rooms[code] { listener(room) }
        return ListenerToken { [weak self] in
            self?.listeners[code]?.removeValue(forKey: id)
        }
    }
}

final class ListenerToken {
    private let cancel: () -> Void
    init(_ cancel: @escaping () -> Void) { self.cancel = cancel }
    func remove() { cancel() }
}
