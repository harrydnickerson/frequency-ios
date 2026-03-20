import SwiftUI

struct PlayerListView: View {
    let players: [Player]
    var currentPlayerId: String? = nil
    var scores: [String: Int]? = nil  // optional per-player scores

    var body: some View {
        VStack(spacing: 8) {
            ForEach(players) { player in
                HStack(spacing: 10) {
                    Circle()
                        .fill(playerColor(for: player.id))
                        .frame(width: 10, height: 10)

                    Text(player.name)
                        .font(.subheadline)
                        .foregroundStyle(player.id == currentPlayerId ? Color.freqPink : .white)
                        .fontWeight(player.id == currentPlayerId ? .semibold : .regular)

                    if player.isHost {
                        Text("HOST")
                            .font(.caption2)
                            .fontWeight(.bold)
                            .foregroundStyle(Color.freqTurquoise)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.freqTurquoise.opacity(0.15))
                            .clipShape(Capsule())
                    }

                    Spacer()

                    if let scores, let pts = scores[player.id] {
                        Text("\(pts) pts")
                            .font(.caption)
                            .foregroundStyle(Color.freqTextMuted)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(player.id == currentPlayerId
                    ? Color.freqPink.opacity(0.08) : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
    }
}
