import Foundation

private let letters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")

func generateRoomCode() -> String {
    String((0..<4).map { _ in letters.randomElement()! })
}

func normalizeRoomCode(_ input: String) -> String {
    input.uppercased().filter { $0.isLetter }
}
