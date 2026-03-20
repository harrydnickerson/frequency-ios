import Foundation

func calculateScore(target: Double, guess: Double) -> Int {
    let distance = abs(target - guess)
    return max(0, 5 - Int(distance / 10))
}

func scoreLabel(for score: Int) -> String {
    switch score {
    case 5: return "Perfect"
    case 4: return "Hot"
    case 3: return "Close"
    case 2: return "Warm"
    case 1: return "Cold"
    default: return "Miss"
    }
}

func teamRating(score: Int, maxScore: Int) -> String {
    guard maxScore > 0 else { return "Room to grow" }
    let pct = Double(score) / Double(maxScore)
    switch pct {
    case 0.90...: return "Flawless"
    case 0.75...: return "Brilliant"
    case 0.60...: return "Solid"
    case 0.40...: return "Getting there"
    default:      return "Room to grow"
    }
}

func maxPossibleScore(playerCount: Int, cluesPerPlayer: Int) -> Int {
    // Each card has (n-1) guessers, each scoring max 5
    return playerCount * cluesPerPlayer * (playerCount - 1) * 5
}
