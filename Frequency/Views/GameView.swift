import SwiftUI

struct GameView: View {
    let room: Room
    @EnvironmentObject var playerStore: PlayerStore

    var body: some View {
        ZStack {
            Color.freqBackground.ignoresSafeArea()

            switch room.gamePhase {
            case .clueGiving:
                ClueGivingView(room: room)
                    .environmentObject(playerStore)
            case .guessing:
                GuessingView(room: room)
                    .environmentObject(playerStore)
            default:
                EmptyView()
            }
        }
    }
}

// MARK: - Clue Giving Phase

struct ClueGivingView: View {
    let room: Room
    @EnvironmentObject var playerStore: PlayerStore

    @State private var clueInputs: [String] = []
    @State private var locked = false
    @State private var loading = false
    @State private var error: String?

    private var playerId: String { playerStore.playerId ?? "" }

    private var myCards: [SubRoundState] {
        room.round?.subRounds.filter { $0.ownerId == playerId } ?? []
    }

    private var submittedCount: Int {
        room.round?.clueSubmissions.values.filter { $0 }.count ?? 0
    }

    private var allFilled: Bool {
        clueInputs.indices.allSatisfy { !clueInputs[$0].trimmingCharacters(in: .whitespaces).isEmpty }
    }

    private var iSubmitted: Bool {
        room.round?.clueSubmissions[playerId] == true
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Timer
                ClueTimerView(totalSeconds: clueTimerSeconds)
                    .padding(.horizontal, 20)
                    .padding(.top, 16)

                // Progress
                progressBar

                if iSubmitted {
                    submittedBanner
                } else {
                    // Cards
                    ForEach(Array(myCards.enumerated()), id: \.offset) { idx, card in
                        clueCard(card: card, index: idx)
                    }

                    // Lock In
                    FreqButton(
                        "Lock In Clues",
                        style: .primary,
                        loading: loading,
                        disabled: !allFilled || locked
                    ) {
                        await lockIn()
                    }
                    .padding(.horizontal, 20)
                }
            }
            .padding(.bottom, 40)
        }
        .onAppear {
            if clueInputs.count != myCards.count {
                clueInputs = Array(repeating: "", count: myCards.count)
            }
            SoundService.shared.play(.start)
        }
        .alert("Error", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK") { error = nil }
        } message: { Text(error ?? "") }
    }

    private var progressBar: some View {
        let total = room.players.count
        return VStack(spacing: 6) {
            HStack {
                Text("Players ready")
                    .font(.caption).foregroundStyle(Color.freqTextMuted)
                Spacer()
                Text("\(submittedCount) / \(total)")
                    .font(.caption).fontWeight(.semibold).foregroundStyle(.white)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.freqBorder)
                    Capsule()
                        .fill(Color.freqTurquoise)
                        .frame(width: geo.size.width * (total > 0 ? Double(submittedCount) / Double(total) : 0))
                        .animation(.spring(), value: submittedCount)
                }
            }
            .frame(height: 4)
        }
        .padding(.horizontal, 20)
    }

    private func clueCard(card: SubRoundState, index: Int) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Card \(index + 1) of \(myCards.count)")
                .font(.caption)
                .foregroundStyle(Color.freqTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)

            // Spectrum
            VStack(spacing: 12) {
                HStack {
                    spectrumLabel(card.spectrum.left, side: .left)
                    Spacer()
                    spectrumLabel(card.spectrum.right, side: .right)
                }

                // Target indicator (owner can see it)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        LinearGradient(
                            colors: [Color.freqPink.opacity(0.6), Color.freqTurquoise.opacity(0.6)],
                            startPoint: .leading, endPoint: .trailing
                        )
                        .frame(height: 8).clipShape(Capsule())

                        // Target marker
                        Circle()
                            .fill(Color.white)
                            .frame(width: 16, height: 16)
                            .shadow(color: .white.opacity(0.5), radius: 4)
                            .offset(x: CGFloat(card.targetPosition / 100) * geo.size.width - 8)
                    }
                }
                .frame(height: 16)
            }

            // Clue input
            VStack(alignment: .leading, spacing: 6) {
                Text("Your clue")
                    .font(.caption).foregroundStyle(Color.freqTextMuted)

                if index < clueInputs.count {
                    TextField("Write a clue…", text: $clueInputs[index], axis: .vertical)
                        .padding(12)
                        .background(Color.freqSurface)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.freqBorder, lineWidth: 1))
                        .tint(Color.freqPink)
                        .disabled(locked)
                        .onChange(of: clueInputs[index]) { _, new in
                            if new.count > 60 { clueInputs[index] = String(new.prefix(60)) }
                        }

                    if index < clueInputs.count {
                        Text("\(clueInputs[index].count)/60")
                            .font(.caption2)
                            .foregroundStyle(Color.freqTextMuted)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
            }
        }
        .padding(20)
        .freqCard()
        .padding(.horizontal, 20)
    }

    private func spectrumLabel(_ text: String, side: HorizontalAlignment) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(Color.freqTextMuted)
            .multilineTextAlignment(side == .left ? .leading : .trailing)
            .frame(maxWidth: 140, alignment: side == .left ? .leading : .trailing)
    }

    private var submittedBanner: some View {
        VStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.largeTitle)
                .foregroundStyle(Color.freqTurquoise)
            Text("Clues submitted")
                .font(.headline).foregroundStyle(.white)
            Text("Waiting for others...")
                .font(.subheadline).foregroundStyle(Color.freqTextMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(32)
        .freqCard(glow: Color.freqTurquoise)
        .padding(.horizontal, 20)
    }

    private func lockIn() async {
        loading = true
        do {
            try await submitClues(code: room.code, playerId: playerId, clues: clueInputs)
            locked = true
            SoundService.shared.play(.submit)
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }
}

// MARK: - Guessing Phase

struct GuessingView: View {
    let room: Room
    @EnvironmentObject var playerStore: PlayerStore

    @State private var guessPos: Double = 50
    @State private var guessLocked = false
    @State private var loading = false
    @State private var error: String?
    @State private var didPlayReveal = false

    private var playerId: String { playerStore.playerId ?? "" }
    private var round: RoundState? { room.round }
    private var currentCard: SubRoundState? { round.flatMap { $0.subRounds[safe: $0.currentSubRound] } }
    private var isOwner: Bool { currentCard?.ownerId == playerId }
    private var isHost: Bool { playerId == room.hostId }

    private var myGuess: Double? { currentCard?.guesses[playerId] }
    private var hasGuessed: Bool { myGuess != nil }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                cardHeader
                    .padding(.top, 16)

                if let card = currentCard {
                    if card.revealed {
                        revealView(card: card)
                    } else if isOwner {
                        ownerWatchView(card: card)
                    } else {
                        guesserView(card: card)
                    }
                }
            }
            .padding(.bottom, 40)
        }
        .onChange(of: currentCard?.revealed) { _, revealed in
            if revealed == true && !didPlayReveal {
                didPlayReveal = true
                let myScore = currentCard?.scores[playerId]
                SoundService.shared.playScore(myScore ?? 0)
            }
        }
        .onChange(of: round?.currentSubRound) { _, _ in
            guessPos = 50
            guessLocked = false
            didPlayReveal = false
        }
        .alert("Error", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK") { error = nil }
        } message: { Text(error ?? "") }
    }

    // MARK: Card Header

    private var cardHeader: some View {
        let idx = round?.currentSubRound ?? 0
        let total = round?.subRounds.count ?? 0
        return HStack {
            Text("Card \(idx + 1) of \(total)")
                .font(.caption)
                .foregroundStyle(Color.freqTextMuted)
                .textCase(.uppercase)
                .tracking(1.5)
            Spacer()
        }
        .padding(.horizontal, 20)
    }

    // MARK: Owner Watch View

    private func ownerWatchView(card: SubRoundState) -> some View {
        let guessers = room.players.filter { $0.id != card.ownerId }
        let guessCount = card.guesses.count

        return VStack(spacing: 20) {
            VStack(spacing: 8) {
                Text("Your clue is up")
                    .font(.headline).foregroundStyle(Color.freqPink)
                Text(card.clue)
                    .font(.title3).fontWeight(.semibold).foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
            }
            .frame(maxWidth: .infinity)
            .padding(20)
            .freqCard(glow: Color.freqPink)
            .padding(.horizontal, 20)

            spectrumDisplay(card: card, showTarget: false)

            VStack(spacing: 10) {
                HStack {
                    Text("Guesses")
                        .font(.caption).foregroundStyle(Color.freqTextMuted)
                    Spacer()
                    Text("\(guessCount) / \(guessers.count)")
                        .font(.caption).fontWeight(.semibold).foregroundStyle(.white)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.freqBorder)
                        Capsule()
                            .fill(Color.freqTurquoise)
                            .frame(width: geo.size.width * (guessers.count > 0 ? Double(guessCount) / Double(guessers.count) : 0))
                            .animation(.spring(), value: guessCount)
                    }
                }
                .frame(height: 4)
            }
            .padding(.horizontal, 20)
        }
    }

    // MARK: Guesser View

    private func guesserView(card: SubRoundState) -> some View {
        let owner = room.players.first { $0.id == card.ownerId }
        let guessers = room.players.filter { $0.id != card.ownerId }
        let guessCount = card.guesses.count

        return VStack(spacing: 20) {
            // Clue display
            VStack(spacing: 6) {
                Text("\(owner?.name ?? "Someone")'s clue")
                    .font(.caption).foregroundStyle(Color.freqTextMuted)
                Text(card.clue.isEmpty ? "…" : card.clue)
                    .font(.title3).fontWeight(.bold).foregroundStyle(.white)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(20)
            .freqCard()
            .padding(.horizontal, 20)

            // Slider
            VStack(spacing: 16) {
                let binding = Binding<Double>(
                    get: { hasGuessed ? (myGuess ?? guessPos) : guessPos },
                    set: { if !hasGuessed { guessPos = $0 } }
                )
                SpectrumSliderView(
                    leftLabel: card.spectrum.left,
                    rightLabel: card.spectrum.right,
                    value: binding,
                    disabled: hasGuessed
                )

                if hasGuessed {
                    Text("Guess locked — waiting for others")
                        .font(.caption).foregroundStyle(Color.freqTextMuted)

                    let guessPercent = guessers.count > 0 ? Double(guessCount) / Double(guessers.count) : 0
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.freqBorder)
                            Capsule()
                                .fill(Color.freqTurquoise)
                                .frame(width: geo.size.width * guessPercent)
                                .animation(.spring(), value: guessCount)
                        }
                    }
                    .frame(height: 4)
                } else {
                    FreqButton("Lock In Guess", style: .primary, loading: loading, disabled: guessLocked) {
                        await lockInGuess()
                    }
                }
            }
            .padding(20)
            .freqCard()
            .padding(.horizontal, 20)
        }
    }

    // MARK: Reveal View

    private func revealView(card: SubRoundState) -> some View {
        let owner   = room.players.first { $0.id == card.ownerId }
        let guessers = room.players.filter { $0.id != card.ownerId }
        let markers: [GuessMarker] = guessers.compactMap { p in
            guard let pos = card.guesses[p.id] else { return nil }
            return GuessMarker(id: p.id, position: pos, label: p.name, color: playerColor(for: p.id))
        }

        return VStack(spacing: 20) {
            // Clue
            VStack(spacing: 6) {
                Text("\(owner?.name ?? "Someone")'s clue")
                    .font(.caption).foregroundStyle(Color.freqTextMuted)
                Text(card.clue)
                    .font(.title3).fontWeight(.bold).foregroundStyle(.white)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(20)
            .freqCard()
            .padding(.horizontal, 20)

            // Spectrum with reveal
            spectrumDisplay(card: card, showTarget: true, markers: markers)

            // Scores
            VStack(spacing: 8) {
                Text("Scores")
                    .font(.caption).foregroundStyle(Color.freqTextMuted)
                    .textCase(.uppercase).tracking(1.5)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ForEach(guessers) { player in
                    if let score = card.scores[player.id] {
                        scoreRow(player: player, score: score, isMe: player.id == playerId)
                    }
                }

                Divider().background(Color.freqBorder)

                HStack {
                    Text("Round score")
                        .font(.subheadline).foregroundStyle(Color.freqTextMuted)
                    Spacer()
                    Text("\(card.subRoundScore)")
                        .font(.title3).fontWeight(.bold).foregroundStyle(Color.freqTurquoise)
                }
            }
            .padding(20)
            .freqCard()
            .padding(.horizontal, 20)

            // Advance (host only)
            if isHost {
                let nextOwner = nextCardOwner()
                FreqButton(
                    nextOwner != nil ? "Next: \(nextOwner!)'s clue" : "See Results",
                    style: .primary,
                    loading: loading
                ) {
                    await advance()
                }
                .padding(.horizontal, 20)
            } else {
                Text("Waiting for the host...")
                    .font(.subheadline).foregroundStyle(Color.freqTextMuted)
            }
        }
    }

    private func spectrumDisplay(card: SubRoundState, showTarget: Bool, markers: [GuessMarker] = []) -> some View {
        var binding = Binding.constant(showTarget ? card.targetPosition : 50.0)
        return SpectrumSliderView(
            leftLabel: card.spectrum.left,
            rightLabel: card.spectrum.right,
            value: binding,
            disabled: true,
            targetPosition: showTarget ? card.targetPosition : nil,
            markers: markers
        )
        .padding(20)
        .freqCard()
        .padding(.horizontal, 20)
    }

    private func scoreRow(player: Player, score: Int, isMe: Bool) -> some View {
        HStack(spacing: 12) {
            Circle()
                .fill(playerColor(for: player.id))
                .frame(width: 10, height: 10)

            Text(player.name)
                .font(.subheadline)
                .foregroundStyle(isMe ? Color.freqPink : .white)
                .fontWeight(isMe ? .semibold : .regular)

            Spacer()

            Text(scoreLabel(for: score))
                .font(.caption)
                .foregroundStyle(Color.freqTextMuted)

            Text("\(score)")
                .font(.headline)
                .foregroundStyle(scoreColor(score))
                .frame(width: 24)
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .background(isMe ? Color.freqPink.opacity(0.08) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    private func scoreColor(_ score: Int) -> Color {
        switch score {
        case 5:    return .yellow
        case 4:    return Color.freqTurquoise
        case 3:    return Color(hex: "4ADE80")
        case 2:    return .orange
        case 1:    return .orange.opacity(0.7)
        default:   return Color.freqTextMuted
        }
    }

    private func nextCardOwner() -> String? {
        guard let round else { return nil }
        let next = round.currentSubRound + 1
        guard next < round.subRounds.count else { return nil }
        let ownerId = round.subRounds[next].ownerId
        return room.players.first { $0.id == ownerId }?.name
    }

    private func lockInGuess() async {
        loading = true
        do {
            try await submitGuess(code: room.code, playerId: playerId, position: guessPos)
            guessLocked = true
            SoundService.shared.play(.submit)
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }

    private func advance() async {
        loading = true
        do {
            try await advanceSubRound(code: room.code, room: room)
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }
}

// MARK: - Safe subscript

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
