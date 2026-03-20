import SwiftUI

struct GameOverView: View {
    let room: Room
    @EnvironmentObject var playerStore: PlayerStore
    @EnvironmentObject var roomStore: RoomStore

    private var maxScore: Int {
        maxPossibleScore(playerCount: room.players.count, cluesPerPlayer: room.settings.cluesPerPlayer)
    }

    private var rating: String {
        teamRating(score: room.teamScore, maxScore: maxScore)
    }

    private var pct: Double {
        maxScore > 0 ? Double(room.teamScore) / Double(maxScore) : 0
    }

    var body: some View {
        ZStack {
            Color.freqBackground.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 28) {
                    // Header
                    Text("Game Over")
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(colors: [Color.freqPink, Color.freqTurquoise],
                                           startPoint: .leading, endPoint: .trailing)
                        )
                        .padding(.top, 56)

                    // Score card
                    VStack(spacing: 16) {
                        Text(rating)
                            .font(.system(size: 28, weight: .black))
                            .foregroundStyle(.white)

                        Text("\(room.teamScore)")
                            .font(.system(size: 72, weight: .black, design: .rounded))
                            .foregroundStyle(Color.freqTurquoise)

                        Text("out of \(maxScore) points")
                            .font(.subheadline)
                            .foregroundStyle(Color.freqTextMuted)

                        // Progress bar
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.freqBorder)
                                Capsule()
                                    .fill(
                                        LinearGradient(colors: [Color.freqPink, Color.freqTurquoise],
                                                       startPoint: .leading, endPoint: .trailing)
                                    )
                                    .frame(width: geo.size.width * pct)
                                    .animation(.spring(duration: 1), value: pct)
                            }
                        }
                        .frame(height: 8)

                        Text(String(format: "%.0f%% of max possible", pct * 100))
                            .font(.caption)
                            .foregroundStyle(Color.freqTextMuted)
                    }
                    .padding(24)
                    .freqCard(glow: Color.freqTurquoise)
                    .padding(.horizontal, 20)

                    // Players
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Players")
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

                    // Back home
                    FreqButton("Back to Home", style: .secondary) {
                        roomStore.unsubscribe()
                        playerStore.setRoomCode(nil)
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.bottom, 48)
            }
        }
    }
}
