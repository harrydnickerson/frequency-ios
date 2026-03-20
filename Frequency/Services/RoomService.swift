import Foundation

// MARK: - Auth (local stub — replace with Firebase Anonymous Auth tomorrow)

private var _localPlayerId: String = UUID().uuidString

func ensureAuth() async throws -> String {
    _localPlayerId
}

// MARK: - Room Lifecycle

func createRoom(playerName: String, cluesPerPlayer: Int = defaultCluesPerPlayer) async throws -> (code: String, playerId: String) {
    let playerId = try await ensureAuth()
    let code     = generateRoomCode()
    let player   = Player(id: playerId, name: playerName, isHost: true)
    let room     = Room(
        code:      code,
        hostId:    playerId,
        phase:     "lobby",
        players:   [player],
        settings:  GameSettings(cluesPerPlayer: cluesPerPlayer),
        round:     nil,
        teamScore: 0,
        createdAt: Date().timeIntervalSince1970 * 1000
    )
    await LocalBackend.shared.setRoom(room)
    return (code, playerId)
}

func joinRoom(code: String, playerName: String) async throws -> String {
    let playerId = try await ensureAuth()
    var room = try await LocalBackend.shared.getRoom(code)

    if room.phase != "lobby"              { throw FreqError.gameInProgress }
    if room.players.count >= maxPlayers   { throw FreqError.roomFull }
    if room.players.contains(where: { $0.id == playerId }) { return playerId }

    let player = Player(id: playerId, name: playerName, isHost: false)
    room.players.append(player)
    await LocalBackend.shared.setRoom(room)
    return playerId
}

// MARK: - Game Flow

func startGame(code: String, hostId: String) async throws {
    var room = try await LocalBackend.shared.getRoom(code)
    guard room.hostId == hostId            else { throw FreqError.notHost }
    guard room.players.count >= minPlayers else { throw FreqError.notEnoughPlayers }

    room.round = buildRound(players: room.players, cluesPerPlayer: room.settings.cluesPerPlayer)
    room.phase = "clue_giving"
    await LocalBackend.shared.setRoom(room)
}

func submitClues(code: String, playerId: String, clues: [String]) async throws {
    var room  = try await LocalBackend.shared.getRoom(code)
    guard var round = room.round else { return }

    var cardIndex = 0
    for i in 0..<round.subRounds.count {
        if round.subRounds[i].ownerId == playerId {
            round.subRounds[i].clue = clues[safe: cardIndex] ?? ""
            cardIndex += 1
        }
    }
    round.clueSubmissions[playerId] = true
    let allSubmitted = room.players.allSatisfy { round.clueSubmissions[$0.id] == true }
    room.round = round
    if allSubmitted { room.phase = "guessing" }
    await LocalBackend.shared.setRoom(room)
}

func submitGuess(code: String, playerId: String, position: Double) async throws {
    var room = try await LocalBackend.shared.getRoom(code)
    guard var round = room.round else { return }

    let idx = round.currentSubRound
    guard idx < round.subRounds.count else { return }
    var sub = round.subRounds[idx]

    sub.guesses[playerId] = position
    let guessers = room.players.filter { $0.id != sub.ownerId }

    if guessers.allSatisfy({ sub.guesses[$0.id] != nil }) {
        var scores: [String: Int] = [:]
        var total = 0
        for (pid, pos) in sub.guesses {
            let pts = calculateScore(target: sub.targetPosition, guess: pos)
            scores[pid] = pts
            total += pts
        }
        sub.scores        = scores
        sub.subRoundScore = total
        sub.revealed      = true
    }
    round.subRounds[idx] = sub
    room.round = round
    await LocalBackend.shared.setRoom(room)
}

func advanceSubRound(code: String, room: Room) async throws {
    var updated = room
    guard let round = updated.round else { return }
    let next = round.currentSubRound + 1

    if next >= round.subRounds.count {
        let total = round.subRounds.reduce(0) { $0 + $1.subRoundScore }
        updated.teamScore += total
        updated.phase      = "game_over"
    } else {
        updated.round!.currentSubRound = next
    }
    await LocalBackend.shared.setRoom(updated)
}

// MARK: - Round Builder

private func buildRound(players: [Player], cluesPerPlayer: Int) -> RoundState {
    let totalCards = players.count * cluesPerPlayer
    let spectrums  = presetSpectrums.shuffled().prefix(totalCards)

    var subs: [SubRoundState] = []
    for (pi, player) in players.enumerated() {
        for j in 0..<cluesPerPlayer {
            subs.append(SubRoundState(
                ownerId:        player.id,
                spectrum:       spectrums[spectrums.startIndex + pi * cluesPerPlayer + j],
                targetPosition: Double.random(in: 10...90).rounded(),
                clue:           "",
                guesses:        [:],
                scores:         [:],
                subRoundScore:  0,
                revealed:       false
            ))
        }
    }

    return RoundState(
        startedAt:       Date().timeIntervalSince1970 * 1000,
        subRounds:       subs.shuffled(),
        clueSubmissions: [:],
        currentSubRound: 0
    )
}

// MARK: - Errors

enum FreqError: LocalizedError {
    case roomNotFound, gameInProgress, roomFull, notHost, notEnoughPlayers

    var errorDescription: String? {
        switch self {
        case .roomNotFound:     return "Room not found"
        case .gameInProgress:   return "Game already in progress"
        case .roomFull:         return "Room is full"
        case .notHost:          return "Only the host can do that"
        case .notEnoughPlayers: return "Need at least 2 players"
        }
    }
}

// MARK: - Helpers

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
