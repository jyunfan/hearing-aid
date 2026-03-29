import Combine
import SwiftData
import SwiftUI
import AVFoundation
import UIKit

struct ContentView: View {

    @StateObject private var audioService = AudioService()
    @StateObject private var speechService = SpeechService()
    @Environment(\.modelContext) private var modelContext

    @State private var permissionGranted = false
    @State private var showRecords = false
    @State private var cancellables = Set<AnyCancellable>()
    @State private var hasStartedRecognition = false
    @State private var lastNotificationTime: CFAbsoluteTime = 0

    private let hapticGenerator = UINotificationFeedbackGenerator()

    /// Minimum seconds between notifications to avoid spam in noisy environments
    private let notificationCooldown: TimeInterval = 10

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                Spacer()

                statusIndicator

                liveTranscriptSection

                Spacer()

                listenButton

                Button {
                    showRecords = true
                } label: {
                    Label("歷史紀錄", systemImage: "list.bullet")
                        .font(.headline)
                }
                .padding(.bottom, 32)
            }
            .padding()
            .navigationTitle("HearingAid")
            .sheet(isPresented: $showRecords) {
                RecordListView()
            }
            .onAppear {
                requestPermissions()
            }
        }
    }

    // MARK: - 狀態指示圓圈

    private var statusIndicator: some View {
        Circle()
            .fill(statusColor)
            .frame(width: 120, height: 120)
            .shadow(color: statusColor.opacity(0.5), radius: audioService.isVoiceDetected ? 20 : 0)
            .animation(.easeInOut(duration: 0.3), value: audioService.isVoiceDetected)
            .overlay {
                VStack(spacing: 4) {
                    Image(systemName: audioService.isRunning ? "ear.fill" : "ear")
                        .font(.system(size: 36))
                        .foregroundStyle(.white)
                    Text(statusText)
                        .font(.caption)
                        .foregroundStyle(.white)
                }
            }
    }

    private var statusColor: Color {
        if !audioService.isRunning { return .gray }
        return audioService.isVoiceDetected ? .green : .blue
    }

    private var statusText: String {
        if !audioService.isRunning { return "已停止" }
        return audioService.isVoiceDetected ? "偵測到聲音" : "監聽中..."
    }

    // MARK: - 即時文字

    private var liveTranscriptSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !speechService.liveText.isEmpty {
                Text("即時辨識：")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(speechService.liveText)
                    .font(.body)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .frame(minHeight: 80)
    }

    // MARK: - 按鈕

    private var listenButton: some View {
        Button {
            toggleListening()
        } label: {
            Text(audioService.isRunning ? "停止監聽" : "開始監聽")
                .font(.title2.bold())
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(audioService.isRunning ? Color.red : Color.blue)
                .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .disabled(!permissionGranted)
    }

    // MARK: - 控制邏輯

    private func requestPermissions() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }

        AVAudioApplication.requestRecordPermission(completionHandler: { granted in
            guard granted else { return }
            SpeechService.requestAuthorization { speechGranted in
                permissionGranted = speechGranted
            }
        })
    }

    private func toggleListening() {
        if audioService.isRunning {
            stopListening()
        } else {
            startListening()
        }
    }

    private func startListening() {
        cancellables.removeAll()
        hasStartedRecognition = false

        speechService.onFinalResult = { text, duration in
            guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            let record = TranscriptRecord(text: text, duration: duration)
            modelContext.insert(record)
            try? modelContext.save()
        }

        audioService.onBufferReceived = { [self] buffer in
            if !hasStartedRecognition {
                speechService.startRecognition()
                hasStartedRecognition = true
            }
            speechService.appendBuffer(buffer)
        }

        audioService.$isVoiceDetected
            .removeDuplicates()
            .sink { [self] detected in
                if detected {
                    triggerHaptic()
                    sendLocalNotificationIfNeeded()
                } else if hasStartedRecognition {
                    speechService.stopRecognition()
                    hasStartedRecognition = false
                }
            }
            .store(in: &cancellables)

        do {
            try audioService.start()
        } catch {
            print("啟動錄音失敗：\(error)")
        }
    }

    private func stopListening() {
        audioService.stop()
        speechService.stopRecognition()
        cancellables.removeAll()
        hasStartedRecognition = false
    }

    // MARK: - 提醒

    private func triggerHaptic() {
        hapticGenerator.notificationOccurred(.warning)
    }

    private func sendLocalNotificationIfNeeded() {
        let now = CFAbsoluteTimeGetCurrent()
        guard now - lastNotificationTime >= notificationCooldown else { return }
        lastNotificationTime = now

        let content = UNMutableNotificationContent()
        content.title = "有人在說話"
        content.body = "偵測到附近有人聲，請注意"
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: TranscriptRecord.self, inMemory: true)
}
