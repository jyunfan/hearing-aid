import Accelerate
import AVFoundation
import Foundation

/// 負責持續錄音與 VAD（人聲偵測）
class AudioService: ObservableObject {

    private let audioEngine = AVAudioEngine()
    @Published var isRunning = false

    /// 當偵測到人聲時，回傳音訊 buffer
    var onBufferReceived: ((AVAudioPCMBuffer) -> Void)?

    /// VAD 狀態變化（有人聲 / 無人聲）
    @Published var isVoiceDetected = false

    /// RMS 門檻，超過此值判定為有人聲
    var threshold: Float = 0.001

    /// 靜音持續多久後判定語音結束（秒）
    private let silenceTimeout: TimeInterval = 1.5
    private var lastVoiceTime: CFAbsoluteTime = 0
    private var silenceTimer: Timer?

    func start() throws {
        guard !isRunning else { return }

        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try session.setActive(true)

        let inputNode = audioEngine.inputNode
        let format = inputNode.outputFormat(forBus: 0)

        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            self?.processBuffer(buffer)
        }

        audioEngine.prepare()
        try audioEngine.start()
        isRunning = true
    }

    func stop() {
        guard isRunning else { return }
        audioEngine.inputNode.removeTap(onBus: 0)
        audioEngine.stop()
        silenceTimer?.invalidate()
        silenceTimer = nil
        isRunning = false

        DispatchQueue.main.async { [weak self] in
            self?.isVoiceDetected = false
        }
    }

    private func processBuffer(_ buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData?[0] else { return }
        let frameLength = vDSP_Length(buffer.frameLength)

        var rms: Float = 0
        vDSP_rmsqv(channelData, 1, &rms, frameLength)

        if rms > threshold {
            lastVoiceTime = CFAbsoluteTimeGetCurrent()
            onBufferReceived?(buffer)

            DispatchQueue.main.async { [weak self] in
                guard let self, !self.isVoiceDetected else { return }
                self.isVoiceDetected = true
                self.startSilenceTimer()
            }
        }
    }

    private func startSilenceTimer() {
        silenceTimer?.invalidate()
        silenceTimer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { [weak self] _ in
            guard let self else { return }
            let elapsed = CFAbsoluteTimeGetCurrent() - self.lastVoiceTime
            if elapsed > self.silenceTimeout {
                self.isVoiceDetected = false
                self.silenceTimer?.invalidate()
                self.silenceTimer = nil
            }
        }
    }
}
