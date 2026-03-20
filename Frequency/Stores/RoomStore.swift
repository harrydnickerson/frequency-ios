import Foundation

@MainActor
class RoomStore: ObservableObject {
    @Published var room: Room?
    @Published var error: String?

    private var token: ListenerToken?
    private var lastPlayerCount = 0

    func subscribe(to code: String) {
        token?.remove()
        token = LocalBackend.shared.subscribe(code: code) { [weak self] room in
            guard let self else { return }
            let prev = self.lastPlayerCount
            self.lastPlayerCount = room.players.count
            if prev > 0 && room.players.count != prev {
                SoundService.shared.play(.join)
            }
            self.room = room
        }
    }

    func unsubscribe() {
        token?.remove()
        token    = nil
        room     = nil
        error    = nil
        lastPlayerCount = 0
    }
}
