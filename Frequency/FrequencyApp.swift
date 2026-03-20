import SwiftUI

@main
struct FrequencyApp: App {
    @StateObject private var playerStore = PlayerStore()
    @StateObject private var roomStore   = RoomStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(playerStore)
                .environmentObject(roomStore)
        }
    }
}
