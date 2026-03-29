import Foundation
import SwiftData

@Model
class TranscriptRecord {
    var text: String
    var timestamp: Date
    var duration: TimeInterval

    var formattedDuration: String {
        String(format: "%.1f 秒", duration)
    }

    init(text: String, timestamp: Date = .now, duration: TimeInterval = 0) {
        self.text = text
        self.timestamp = timestamp
        self.duration = duration
    }
}
