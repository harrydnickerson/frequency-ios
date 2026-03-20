import SwiftUI
import FirebaseCore

@main
struct FrequencyApp: App {
    @StateObject private var playerStore = PlayerStore()
    @StateObject private var roomStore   = RoomStore()

    init() {
        FirebaseApp.configure()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(playerStore)
                .environmentObject(roomStore)
        }
    }
}
