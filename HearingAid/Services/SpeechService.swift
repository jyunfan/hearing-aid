import AVFoundation
import Foundation
import Speech

/// 負責語音轉文字，使用 Apple Speech Framework
class SpeechService: ObservableObject {

    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?

    @Published var liveText: String = ""

    /// 辨識完成時的 callback，回傳最終文字與持續時間
    var onFinalResult: ((String, TimeInterval) -> Void)?

    private var startTime: Date?

    static func requestAuthorization(completion: @escaping (Bool) -> Void) {
        SFSpeechRecognizer.requestAuthorization { status in
            DispatchQueue.main.async {
                completion(status == .authorized)
            }
        }
    }

    func startRecognition() {
        stopRecognition()

        guard let recognizer, recognizer.isAvailable else { return }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.addsPunctuation = true
        request.requiresOnDeviceRecognition = false

        startTime = Date()

        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            guard let self else { return }

            if let error {
                print("[Speech] error: \(error.localizedDescription)")
                return
            }

            if let result {
                let text = result.bestTranscription.formattedString
                DispatchQueue.main.async {
                    self.liveText = text
                }

                if result.isFinal {
                    let duration = Date().timeIntervalSince(self.startTime ?? Date())
                    self.onFinalResult?(text, duration)
                    DispatchQueue.main.async {
                        self.liveText = ""
                    }
                    self.recognitionRequest = nil
                    self.recognitionTask = nil
                }
            }
        }

        self.recognitionRequest = request
    }

    func appendBuffer(_ buffer: AVAudioPCMBuffer) {
        recognitionRequest?.append(buffer)
    }

    /// 停止辨識（標記音訊結束，讓 recognizer 回傳 final result）
    func stopRecognition() {
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        // Don't cancel — let the task deliver final results after endAudio()
        recognitionTask = nil
    }
}
