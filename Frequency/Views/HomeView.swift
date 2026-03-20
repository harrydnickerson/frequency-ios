import SwiftUI

enum HomeMode { case home, create, join }

struct HomeView: View {
    @EnvironmentObject var playerStore: PlayerStore
    @EnvironmentObject var roomStore: RoomStore

    @State private var mode: HomeMode = .home
    @State private var name = ""
    @State private var code = ""
    @State private var cluesPerPlayer = defaultCluesPerPlayer
    @State private var loading = false
    @State private var error: String?

    var body: some View {
        ZStack {
            Color.freqBackground.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 32) {
                    // Header
                    VStack(spacing: 8) {
                        Text("FREQUENCY")
                            .font(.system(size: 36, weight: .black, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [Color.freqPink, Color.freqTurquoise],
                                    startPoint: .leading, endPoint: .trailing
                                )
                            )
                        Text("A spectrum guessing party game")
                            .font(.subheadline)
                            .foregroundStyle(Color.freqTextMuted)
                    }
                    .padding(.top, 60)

                    // Mode card
                    VStack(spacing: 20) {
                        switch mode {
                        case .home:
                            homeButtons
                        case .create:
                            createForm
                        case .join:
                            joinForm
                        }
                    }
                    .padding(24)
                    .freqCard()
                    .padding(.horizontal, 20)
                }
                .padding(.bottom, 40)
            }
        }
        .alert("Error", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK") { error = nil }
        } message: {
            Text(error ?? "")
        }
    }

    // MARK: - Home Buttons

    private var homeButtons: some View {
        VStack(spacing: 14) {
            Text("Let's play")
                .font(.title2).fontWeight(.bold)
                .foregroundStyle(.white)

            FreqButton("Create a Room", style: .primary) { mode = .create }
            FreqButton("Join a Room",   style: .secondary) { mode = .join }
        }
    }

    // MARK: - Create Form

    private var createForm: some View {
        VStack(spacing: 20) {
            formHeader("Create a Room")

            FreqTextField("Your name", text: $name)

            VStack(alignment: .leading, spacing: 8) {
                Text("Clues per player: \(cluesPerPlayer)")
                    .font(.subheadline)
                    .foregroundStyle(Color.freqTextMuted)
                Slider(value: Binding(
                    get: { Double(cluesPerPlayer) },
                    set: { cluesPerPlayer = Int($0) }
                ), in: Double(minCluesPerPlayer)...Double(maxCluesPerPlayer), step: 1)
                .tint(Color.freqPink)
            }

            FreqButton("Create", style: .primary, loading: loading, disabled: name.trimmingCharacters(in: .whitespaces).isEmpty) {
                await createRoom()
            }

            FreqButton("Back", style: .ghost) { mode = .home }
        }
    }

    // MARK: - Join Form

    private var joinForm: some View {
        VStack(spacing: 20) {
            formHeader("Join a Room")

            FreqTextField("Your name", text: $name)
            FreqTextField("Room code", text: Binding(
                get: { code },
                set: { code = normalizeRoomCode($0) }
            ))
            .textInputAutocapitalization(.characters)

            FreqButton("Join", style: .primary, loading: loading,
                       disabled: name.trimmingCharacters(in: .whitespaces).isEmpty || code.count < 4) {
                await joinRoom()
            }

            FreqButton("Back", style: .ghost) { mode = .home }
        }
    }

    private func formHeader(_ title: String) -> some View {
        Text(title)
            .font(.title3).fontWeight(.bold)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Actions

    private func createRoom() async {
        loading = true
        do {
            let trimmed = name.trimmingCharacters(in: .whitespaces)
            let result = try await Frequency.createRoom(playerName: trimmed, cluesPerPlayer: cluesPerPlayer)
            playerStore.setPlayer(id: result.playerId, name: trimmed)
            playerStore.setRoomCode(result.code)
            roomStore.subscribe(to: result.code)
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }

    private func joinRoom() async {
        loading = true
        do {
            let trimmed = name.trimmingCharacters(in: .whitespaces)
            let playerId = try await Frequency.joinRoom(code: code, playerName: trimmed)
            playerStore.setPlayer(id: playerId, name: trimmed)
            playerStore.setRoomCode(code)
            roomStore.subscribe(to: code)
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }
}

// MARK: - Reusable UI Components

enum FreqButtonStyle { case primary, secondary, ghost, danger }

struct FreqButton: View {
    let label: String
    let style: FreqButtonStyle
    var loading: Bool = false
    var disabled: Bool = false
    let action: () async -> Void

    init(_ label: String, style: FreqButtonStyle = .primary, loading: Bool = false, disabled: Bool = false, action: @escaping () async -> Void) {
        self.label    = label
        self.style    = style
        self.loading  = loading
        self.disabled = disabled
        self.action   = action
    }

    // Sync variant
    init(_ label: String, style: FreqButtonStyle = .primary, action: @escaping () -> Void) {
        self.label    = label
        self.style    = style
        self.loading  = false
        self.disabled = false
        self.action   = { action() }
    }

    var body: some View {
        Button {
            Task { await action() }
        } label: {
            HStack(spacing: 8) {
                if loading {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(.white)
                        .scaleEffect(0.8)
                }
                Text(label)
                    .font(.system(.body, design: .rounded))
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(bgColor)
            .foregroundStyle(fgColor)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(borderColor, lineWidth: 1)
            )
            .opacity((disabled || loading) ? 0.5 : 1)
        }
        .disabled(disabled || loading)
    }

    private var bgColor: Color {
        switch style {
        case .primary:   return Color.freqPink
        case .secondary: return Color.freqTurquoise.opacity(0.15)
        case .ghost:     return .clear
        case .danger:    return Color.red.opacity(0.2)
        }
    }
    private var fgColor: Color {
        switch style {
        case .primary: return .white
        case .danger:  return .red
        default:       return .white
        }
    }
    private var borderColor: Color {
        switch style {
        case .primary:   return .clear
        case .secondary: return Color.freqTurquoise.opacity(0.4)
        case .ghost:     return Color.freqBorder
        case .danger:    return Color.red.opacity(0.4)
        }
    }
}

struct FreqTextField: View {
    let placeholder: String
    @Binding var text: String

    init(_ placeholder: String, text: Binding<String>) {
        self.placeholder = placeholder
        self._text       = text
    }

    var body: some View {
        TextField(placeholder, text: $text)
            .padding(12)
            .background(Color.freqSurface)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.freqBorder, lineWidth: 1))
            .tint(Color.freqPink)
    }
}
