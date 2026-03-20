import SwiftUI

struct LobbyView: View {
    let room: Room
    @EnvironmentObject var playerStore: PlayerStore
    @State private var loading = false
    @State private var error: String?

    private var isHost: Bool { playerStore.playerId == room.hostId }
    private var canStart: Bool { room.players.count >= minPlayers }

    var body: some View {
        ZStack {
            Color.freqBackground.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {
                    // Title
                    Text("FREQUENCY")
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(colors: [Color.freqPink, Color.freqTurquoise],
                                           startPoint: .leading, endPoint: .trailing)
                        )
                        .padding(.top, 48)

                    // Room Code
                    VStack(spacing: 6) {
                        Text("Room Code")
                            .font(.caption)
                            .foregroundStyle(Color.freqTextMuted)
                            .textCase(.uppercase)
                            .tracking(2)
                        Text(room.code)
                            .font(.system(size: 44, weight: .black, design: .monospaced))
                            .foregroundStyle(.white)
                            .kerning(8)
                        Text("Share this code with friends")
                            .font(.caption)
                            .foregroundStyle(Color.freqTextMuted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(24)
                    .freqCard(glow: Color.freqTurquoise)
                    .padding(.horizontal, 20)

                    // Settings
                    VStack(spacing: 8) {
                        HStack {
                            Text("Clues per player")
                                .font(.subheadline)
                                .foregroundStyle(Color.freqTextMuted)
                            Spacer()
                            Text("\(room.settings.cluesPerPlayer)")
                                .font(.subheadline).fontWeight(.semibold)
                                .foregroundStyle(.white)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 14)
                    .freqCard()
                    .padding(.horizontal, 20)

                    // Players
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Players (\(room.players.count)/\(maxPlayers))")
                            .font(.caption)
                            .foregroundStyle(Color.freqTextMuted)
                            .textCase(.uppercase)
                            .tracking(2)
                            .padding(.horizontal, 4)

                        PlayerListView(players: room.players, currentPlayerId: playerStore.playerId)
                    }
                    .padding(20)
                    .freqCard()
                    .padding(.horizontal, 20)

                    // Start / Waiting
                    VStack(spacing: 12) {
                        if isHost {
                            if !canStart {
                                Text("Waiting for more players...")
                                    .font(.subheadline)
                                    .foregroundStyle(Color.freqTextMuted)
                            }
                            FreqButton(
                                "Start Game",
                                style: .primary,
                                loading: loading,
                                disabled: !canStart
                            ) {
                                await start()
                            }
                        } else {
                            Text("Waiting for the host to start...")
                                .font(.subheadline)
                                .foregroundStyle(Color.freqTextMuted)
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.bottom, 40)
            }
        }
        .alert("Error", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK") { error = nil }
        } message: { Text(error ?? "") }
    }

    private func start() async {
        loading = true
        do {
            try await startGame(code: room.code, hostId: room.hostId)
            SoundService.shared.play(.start)
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }
}
