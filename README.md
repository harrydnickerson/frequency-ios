# Frequency iOS

Native iOS client for [Frequency](https://github.com/harrydnickerson/frequency) — a spectrum-based multiplayer party game.

> iOS and web players share the **same Firebase backend** and can play together in real time.

## Setup

### 1. Firebase Configuration

The iOS app connects to the same Firebase project as the web app (`frequency-ad96e`).

You need to register an iOS app in the Firebase console:

1. Go to [Firebase Console → frequency-ad96e](https://console.firebase.google.com/project/frequency-ad96e)
2. Add an iOS app with bundle ID `com.frequency.app`
3. Download `GoogleService-Info.plist`
4. Place it at `Frequency/GoogleService-Info.plist` (gitignored)

### 2. Generate Xcode Project

```bash
brew install xcodegen   # if not already installed
xcodegen generate
```

This creates `Frequency.xcodeproj` with Firebase resolved via Swift Package Manager.

### 3. Open & Run

```bash
open Frequency.xcodeproj
```

Select a simulator or device and run (⌘R).

> **First build:** SPM will fetch Firebase (~500MB). This takes a few minutes.

---

## Game Rules

- **2–12 players**, same room code works on iOS and web
- **Clue Giving (180s):** Each player writes one clue per card hinting at a hidden position on a spectrum
- **Guessing:** Players drag a slider to guess the position; revealed one card at a time
- **Scoring:** 5 points for exact hit, −1 per 10 units of distance (0 minimum)
- **Team score:** Collaborative — everyone wins or loses together

## Architecture

| Layer | Technology |
|-------|-----------|
| UI | SwiftUI |
| State | `@ObservableObject` + `@EnvironmentObject` |
| Backend | Firebase Firestore (real-time) + Anonymous Auth |
| Audio | `AVAudioEngine` (procedural synthesis — no audio files) |
| Persistence | `UserDefaults` (player name/room across sessions) |

## Project Structure

```
Frequency/
├── FrequencyApp.swift       — Entry point, Firebase init
├── ContentView.swift        — Root router (phase → screen)
├── Models/GameModels.swift  — Room, Player, SubRoundState, etc.
├── Lib/
│   ├── Constants.swift      — 100 preset spectrums + game constants
│   ├── Scoring.swift        — Score calculation + ratings
│   ├── RoomCode.swift       — 4-letter code generation
│   └── FrequencyTheme.swift — Miami dark color palette
├── Services/
│   ├── RoomService.swift    — All Firestore operations (mirrors web)
│   └── SoundService.swift   — Procedural audio synthesis
├── Stores/
│   ├── PlayerStore.swift    — Persisted player identity
│   └── RoomStore.swift      — Real-time Firestore room listener
└── Views/
    ├── HomeView.swift        — Create / Join room
    ├── LobbyView.swift       — Pre-game lobby + room code display
    ├── GameView.swift        — Clue giving + guessing phases
    ├── GameOverView.swift    — Results + ratings
    └── Components/
        ├── SpectrumSliderView.swift  — Draggable 0–100 spectrum
        ├── ClueTimerView.swift       — 3-minute countdown
        └── PlayerListView.swift      — Player list with color dots
```
