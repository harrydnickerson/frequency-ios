import SwiftUI

struct GuessMarker: Identifiable {
    let id: String
    let position: Double   // 0–100
    let label: String
    let color: Color
}

struct SpectrumSliderView: View {
    let leftLabel: String
    let rightLabel: String
    @Binding var value: Double         // 0–100
    var disabled: Bool = false
    var targetPosition: Double? = nil  // shown after reveal
    var markers: [GuessMarker] = []

    private var positionHint: String {
        switch value {
        case ..<15:  return "Way left"
        case ..<35:  return "Left"
        case ..<65:  return "Middle"
        case ..<85:  return "Right"
        default:     return "Way right"
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            // Labels
            HStack {
                Text(leftLabel)
                    .font(.caption)
                    .foregroundStyle(Color.freqTextMuted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(rightLabel)
                    .font(.caption)
                    .foregroundStyle(Color.freqTextMuted)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }

            // Track
            GeometryReader { geo in
                let w = geo.size.width
                ZStack(alignment: .leading) {
                    // Background gradient track
                    LinearGradient(
                        colors: [Color.freqPink.opacity(0.6), Color.freqTurquoise.opacity(0.6)],
                        startPoint: .leading, endPoint: .trailing
                    )
                    .frame(height: 8)
                    .clipShape(Capsule())

                    // Guess markers (other players, shown at reveal)
                    ForEach(markers) { m in
                        Circle()
                            .fill(m.color)
                            .frame(width: 14, height: 14)
                            .overlay(Circle().stroke(Color.white.opacity(0.5), lineWidth: 1))
                            .offset(x: CGFloat(m.position / 100) * w - 7)
                            .offset(y: -3)
                    }

                    // Target marker (shown after reveal)
                    if let tp = targetPosition {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.white)
                            .frame(width: 4, height: 28)
                            .offset(x: CGFloat(tp / 100) * w - 2)
                    }

                    // Needle (draggable)
                    ZStack {
                        Circle()
                            .fill(disabled ? Color.freqTextMuted : Color.freqPink)
                            .frame(width: 28, height: 28)
                            .shadow(color: Color.freqPink.opacity(0.5), radius: 6)
                        Circle()
                            .stroke(Color.white.opacity(0.6), lineWidth: 1.5)
                            .frame(width: 28, height: 28)
                    }
                    .offset(x: CGFloat(value / 100) * w - 14)
                    .gesture(
                        disabled ? nil : DragGesture(minimumDistance: 0)
                            .onChanged { drag in
                                let raw = Double(drag.location.x / w) * 100
                                let clamped = max(0, min(100, raw))
                                value = clamped
                                SoundService.shared.playDrag(position: clamped)
                            }
                    )
                }
                .frame(height: 28)
                .contentShape(Rectangle())
                .gesture(
                    disabled ? nil : DragGesture(minimumDistance: 0)
                        .onChanged { drag in
                            let raw = Double(drag.location.x / w) * 100
                            let clamped = max(0, min(100, raw))
                            value = clamped
                            SoundService.shared.playDrag(position: clamped)
                        }
                )
            }
            .frame(height: 28)

            // Labels under markers on reveal
            if !markers.isEmpty {
                VStack(spacing: 4) {
                    ForEach(markers) { m in
                        HStack(spacing: 6) {
                            Circle().fill(m.color).frame(width: 8, height: 8)
                            Text(m.label).font(.caption2).foregroundStyle(.white)
                            Spacer()
                        }
                    }
                }
            }

            // Position hint (only when interactive)
            if !disabled && targetPosition == nil {
                Text(positionHint)
                    .font(.caption2)
                    .foregroundStyle(Color.freqTurquoise)
            }
        }
    }
}
