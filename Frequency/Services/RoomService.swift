import Foundation
import FirebaseAuth
import FirebaseFirestore

// MARK: - Auth

func ensureAuth() async throws -> String {
    if let uid = Auth.auth().currentUser?.uid { return uid }
    let result = try await Auth.auth().signInAnonymously()
    return result.user.uid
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
    try Firestore.firestore().collection("rooms").document(code).setData(from: room)
    return (code, playerId)
}

func joinRoom(code: String, playerName: String) async throws -> String {
    let playerId = try await ensureAuth()
    let ref      = Firestore.firestore().collection("rooms").document(code)
    let snap     = try await ref.getDocument()

    guard snap.exists else { throw FreqError.roomNotFound }
    let room = try snap.data(as: Room.self)

    if room.phase != "lobby"          { throw FreqError.gameInProgress }
    if room.players.count >= maxPlayers { throw FreqError.roomFull }
    if room.players.contains(where: { $0.id == playerId }) { return playerId }

    let player = Player(id: playerId, name: playerName, isHost: false)
    try await ref.updateData(["players": FieldValue.arrayUnion([try Firestore.Encoder().encode(player)])])
    return playerId
}

// MARK: - Game Flow

func startGame(code: String, hostId: String) async throws {
    let ref  = Firestore.firestore().collection("rooms").document(code)
    let snap = try await ref.getDocument()
    guard snap.exists else { throw FreqError.roomNotFound }
    let room = try snap.data(as: Room.self)

    guard room.hostId == hostId            else { throw FreqError.notHost }
    guard room.players.count >= minPlayers else { throw FreqError.notEnoughPlayers }

    let round = buildRound(players: room.players, cluesPerPlayer: room.settings.cluesPerPlayer)
    let roundData = try Firestore.Encoder().encode(round)
    try await ref.updateData(["phase": "clue_giving", "round": roundData])
}

func submitClues(code: String, playerId: String, clues: [String]) async throws {
    let ref = Firestore.firestore().collection("rooms").document(code)

    try await Firestore.firestore().runTransaction { transaction, errorPointer in
        let snap: DocumentSnapshot
        do { snap = try transaction.getDocument(ref) }
        catch { errorPointer?.pointee = error as NSError; return nil }

        guard snap.exists else { errorPointer?.pointee = FreqError.roomNotFound as NSError; return nil }

        do {
            var room = try snap.data(as: Room.self)
            guard var round = room.round else { return nil }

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

            let roundData = try Firestore.Encoder().encode(round)
            var updates: [String: Any] = ["round": roundData]
            if allSubmitted { updates["phase"] = "guessing" }
            transaction.updateData(updates, forDocument: ref)
        } catch {
            errorPointer?.pointee = error as NSError
        }
        return nil
    }
}

func submitGuess(code: String, playerId: String, position: Double) async throws {
    let ref = Firestore.firestore().collection("rooms").document(code)

    try await Firestore.firestore().runTransaction { transaction, errorPointer in
        let snap: DocumentSnapshot
        do { snap = try transaction.getDocument(ref) }
        catch { errorPointer?.pointee = error as NSError; return nil }

        guard snap.exists else { errorPointer?.pointee = FreqError.roomNotFound as NSError; return nil }

        do {
            var room = try snap.data(as: Room.self)
            guard var round = room.round else { return nil }

            let idx = round.currentSubRound
            guard idx < round.subRounds.count else { return nil }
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

            let roundData = try Firestore.Encoder().encode(round)
            transaction.updateData(["round": roundData], forDocument: ref)
        } catch {
            errorPointer?.pointee = error as NSError
        }
        return nil
    }
}

func advanceSubRound(code: String, room: Room) async throws {
    let ref        = Firestore.firestore().collection("rooms").document(code)
    let round      = room.round!
    let next       = round.currentSubRound + 1

    if next >= round.subRounds.count {
        let total = round.subRounds.reduce(0) { $0 + $1.subRoundScore }
        try await ref.updateData([
            "teamScore": FieldValue.increment(Int64(total)),
            "phase":     "game_over",
        ])
    } else {
        var newRound = round
        newRound.currentSubRound = next
        let roundData = try Firestore.Encoder().encode(newRound)
        try await ref.updateData(["round": roundData])
    }
}

// MARK: - Round Builder

private func buildRound(players: [Player], cluesPerPlayer: Int) -> RoundState {
    let totalCards = players.count * cluesPerPlayer
    var spectrums  = presetSpectrums.shuffled().prefix(totalCards).map { $0 }

    var subs: [SubRoundState] = []
    for (pi, player) in players.enumerated() {
        for j in 0..<cluesPerPlayer {
            subs.append(SubRoundState(
                ownerId:        player.id,
                spectrum:       spectrums[pi * cluesPerPlayer + j],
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
