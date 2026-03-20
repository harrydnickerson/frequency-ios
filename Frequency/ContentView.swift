import SwiftUI

struct ContentView: View {
    @EnvironmentObject var playerStore: PlayerStore
    @EnvironmentObject var roomStore: RoomStore

    var body: some View {
        Group {
            if let room = roomStore.room {
                switch room.gamePhase {
                case .lobby:
                    LobbyView(room: room)
                        .environmentObject(playerStore)
                case .clueGiving, .guessing:
                    GameView(room: room)
                        .environmentObject(playerStore)
                case .gameOver:
                    GameOverView(room: room)
                        .environmentObject(playerStore)
                        .environmentObject(roomStore)
                }
            } else {
                HomeView()
                    .environmentObject(playerStore)
                    .environmentObject(roomStore)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            // Restore session if player had an active room
            if let code = playerStore.roomCode, roomStore.room == nil {
                roomStore.subscribe(to: code)
            }
        }
    }
}
