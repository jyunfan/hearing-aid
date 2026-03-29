# HearingAid

An iOS app that continuously listens for nearby speech, transcribes it in real time, and alerts the user via haptic feedback and local notifications. Designed as an accessibility tool for hearing-impaired users.

## How It Works

1. **Audio capture** — `AudioService` records from the microphone and runs voice activity detection (VAD) using RMS energy via Accelerate/vDSP.
2. **Speech recognition** — When voice is detected, audio buffers are streamed to `SpeechService`, which uses Apple's Speech framework (`SFSpeechRecognizer`) for live transcription.
3. **Alerts** — On each voice-detected transition, the user gets a haptic buzz and a local notification (throttled to avoid spam).
4. **History** — Final transcriptions are persisted with SwiftData (`TranscriptRecord`) and browsable/searchable in `RecordListView`.

## Project Structure

```
HearingAid/
  HearingAidApp.swift          App entry point, sets up SwiftData model container
  ContentView.swift             Main UI: status indicator, live transcript, listen toggle
  Models/
    TranscriptRecord.swift      SwiftData model (text, timestamp, duration)
  Views/
    RecordListView.swift        Searchable history list with swipe-to-delete
    RecordDetailView.swift      Full transcript detail view
  Services/
    AudioService.swift          Microphone capture, RMS-based VAD, silence detection
    SpeechService.swift         SFSpeechRecognizer wrapper, streaming recognition
  Info.plist                    Microphone + speech recognition usage descriptions
```

## Requirements

- iOS 17.0+
- iPhone only (`TARGETED_DEVICE_FAMILY: 1`)
- Swift 5.9
- Xcode project generated via [XcodeGen](https://github.com/yonaskolb/XcodeGen) from `project.yml`

## Permissions

| Permission | Reason |
|---|---|
| Microphone | Continuous audio capture for VAD and speech recognition |
| Speech Recognition | On-device (preferred) or server-side transcription |
| Notifications | Alert user when nearby speech is detected |
| Background Audio | Keep listening when app is backgrounded |

## Building

```sh
# Generate Xcode project from project.yml
xcodegen generate

# Open in Xcode
open HearingAid.xcodeproj
```

## Key Design Decisions

- **VAD before recognition** — Speech recognition only starts when RMS exceeds the threshold, saving battery and API quota.
- **Session-per-utterance** — Each voice segment gets its own `SFSpeechRecognitionTask`. When silence is detected (1.5s timeout), the session ends and the final transcript is saved.
- **Notification cooldown** — 10-second minimum between local notifications to prevent spam in noisy environments.
- **On-device preferred** — `requiresOnDeviceRecognition` is set to `false` so it falls back to server-side if the on-device model isn't downloaded, but on-device is used when available.
