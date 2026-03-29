import SwiftData
import SwiftUI

struct RecordListView: View {

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \TranscriptRecord.timestamp, order: .reverse) private var records: [TranscriptRecord]
    @State private var searchText = ""

    private var filteredRecords: [TranscriptRecord] {
        if searchText.isEmpty { return records }
        return records.filter { $0.text.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        NavigationStack {
            List {
                if filteredRecords.isEmpty {
                    ContentUnavailableView(
                        searchText.isEmpty ? "尚無紀錄" : "找不到結果",
                        systemImage: searchText.isEmpty ? "text.bubble" : "magnifyingglass",
                        description: Text(searchText.isEmpty ? "開始監聽後，辨識到的語音會出現在這裡" : "試試其他關鍵字")
                    )
                } else {
                    ForEach(filteredRecords) { record in
                        NavigationLink {
                            RecordDetailView(record: record)
                        } label: {
                            RecordRow(record: record)
                        }
                    }
                    .onDelete(perform: deleteRecords)
                }
            }
            .searchable(text: $searchText, prompt: "搜尋紀錄...")
            .navigationTitle("歷史紀錄")
            .toolbar {
                if !records.isEmpty {
                    EditButton()
                }
            }
        }
    }

    private func deleteRecords(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(filteredRecords[index])
        }
        try? modelContext.save()
    }
}

// MARK: - 單列顯示

struct RecordRow: View {
    let record: TranscriptRecord

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(record.text)
                .lineLimit(2)
                .font(.body)
            HStack {
                Text(record.timestamp, style: .date)
                Text(record.timestamp, style: .time)
                Spacer()
                Text(record.formattedDuration)
                    .foregroundStyle(.secondary)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}
