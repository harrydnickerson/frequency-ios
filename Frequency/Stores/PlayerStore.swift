import Foundation

private struct SavedPlayer: Codable {
    var id: String
    var name: String
    var roomCode: String?
}

@MainActor
class PlayerStore: ObservableObject {
    @Published var playerId: String?
    @Published var playerName: String?
    @Published var roomCode: String?

    private static let key = "frequency-player"

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.key),
           let saved = try? JSONDecoder().decode(SavedPlayer.self, from: data) {
            playerId  = saved.id
            playerName = saved.name
            roomCode  = saved.roomCode
        }
    }

    func setPlayer(id: String, name: String) {
        playerId   = id
        playerName = name
        save()
    }

    func setRoomCode(_ code: String?) {
        roomCode = code
        save()
    }

    func clear() {
        playerId   = nil
        playerName = nil
        roomCode   = nil
        UserDefaults.standard.removeObject(forKey: Self.key)
    }

    private func save() {
        let saved = SavedPlayer(id: playerId ?? "", name: playerName ?? "", roomCode: roomCode)
        if let data = try? JSONEncoder().encode(saved) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }
}
