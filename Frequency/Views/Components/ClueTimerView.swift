import SwiftUI

struct ClueTimerView: View {
    let totalSeconds: Int
    @State private var remaining: Int
    @State private var timer: Timer?

    var onExpire: (() -> Void)? = nil

    init(totalSeconds: Int, onExpire: (() -> Void)? = nil) {
        self.totalSeconds = totalSeconds
        self._remaining   = State(initialValue: totalSeconds)
        self.onExpire     = onExpire
    }

    private var isUrgent: Bool { remaining <= 10 }
    private var pct: Double    { Double(remaining) / Double(totalSeconds) }

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Image(systemName: "timer")
                    .foregroundStyle(isUrgent ? Color.freqPink : Color.freqTurquoise)
                Text(remaining > 0 ? "\(remaining)s" : "Time's up")
                    .font(.system(.headline, design: .monospaced))
                    .foregroundStyle(isUrgent ? Color.freqPink : .white)
                    .animation(.none, value: remaining)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.freqBorder)
                    Capsule()
                        .fill(isUrgent ? Color.freqPink : Color.freqTurquoise)
                        .frame(width: geo.size.width * pct)
                        .animation(.linear(duration: 1), value: pct)
                }
            }
            .frame(height: 4)
        }
        .onAppear { startTimer() }
        .onDisappear { timer?.invalidate() }
    }

    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            guard remaining > 0 else { timer?.invalidate(); return }
            remaining -= 1
            if isUrgent { SoundService.shared.play(.tick) }
            if remaining == 0 { onExpire?() }
        }
    }
}
