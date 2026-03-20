import Foundation

// MARK: - Game Phase

enum GamePhase: String, Codable {
    case lobby       = "lobby"
    case clueGiving  = "clue_giving"
    case guessing    = "guessing"
    case gameOver    = "game_over"
}

// MARK: - Core Models

struct Spectrum: Codable, Equatable {
    let left: String
    let right: String
}

struct Player: Codable, Equatable, Identifiable {
    let id: String
    let name: String
    let isHost: Bool
}

struct GameSettings: Codable {
    var cluesPerPlayer: Int
}

// MARK: - Round Models

struct SubRoundState: Codable {
    let ownerId: String
    let spectrum: Spectrum
    let targetPosition: Double
    var clue: String
    var guesses: [String: Double]
    var scores: [String: Int]
    var subRoundScore: Int
    var revealed: Bool
}

struct RoundState: Codable {
    var startedAt: Double?
    var subRounds: [SubRoundState]
    var clueSubmissions: [String: Bool]
    var currentSubRound: Int
}

// MARK: - Room

struct Room: Codable {
    var code: String
    var hostId: String
    var phase: String          // raw string so we don't break on unknown phases
    var players: [Player]
    var settings: GameSettings
    var round: RoundState?
    var teamScore: Int
    var createdAt: Double

    // Convenience
    var gamePhase: GamePhase { GamePhase(rawValue: phase) ?? .lobby }
}
