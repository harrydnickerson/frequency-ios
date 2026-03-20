import Foundation
import FirebaseFirestore

@MainActor
class RoomStore: ObservableObject {
    @Published var room: Room?
    @Published var error: String?

    private var listener: ListenerRegistration?
    private var lastPlayerCount = 0

    func subscribe(to code: String, onJoin: (() -> Void)? = nil) {
        listener?.remove()
        let ref = Firestore.firestore().collection("rooms").document(code)
        listener = ref.addSnapshotListener { [weak self] snapshot, err in
            guard let self else { return }
            if let err {
                self.error = err.localizedDescription
                return
            }
            guard let snapshot, snapshot.exists else {
                self.error = "Room not found"
                return
            }
            do {
                let room = try snapshot.data(as: Room.self)
                let prevCount = self.lastPlayerCount
                self.lastPlayerCount = room.players.count
                if prevCount > 0 && room.players.count != prevCount {
                    SoundService.shared.play(.join)
                }
                self.room = room
            } catch {
                self.error = "Failed to decode room: \(error)"
            }
        }
    }

    func unsubscribe() {
        listener?.remove()
        listener = nil
        room     = nil
        error    = nil
        lastPlayerCount = 0
    }
}
