import SwiftData
import SwiftUI

@main
struct HearingAidApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: TranscriptRecord.self)
    }
}
