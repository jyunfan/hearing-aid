import SwiftUI

struct RecordDetailView: View {
    let record: TranscriptRecord

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // 時間資訊
                HStack {
                    Label {
                        Text(record.timestamp, format: .dateTime.year().month().day().hour().minute())
                    } icon: {
                        Image(systemName: "clock")
                    }
                    Spacer()
                    Text(record.formattedDuration)
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)

                Divider()

                // 完整文字
                Text(record.text)
                    .font(.body)
                    .textSelection(.enabled)
            }
            .padding()
        }
        .navigationTitle("紀錄詳情")
        .navigationBarTitleDisplayMode(.inline)
    }
}
