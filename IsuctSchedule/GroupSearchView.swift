import ScheduleKit
import SwiftUI

struct GroupSearchView: View {
    @ObservedObject var store: ScheduleStore
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var results: [ScheduleKit.Group] = []
    @State private var isSearching = false
    @State private var searchFailed = false
    private let client = IsuctClient()

    var body: some View {
        List {
            #if os(watchOS)
            TextField("Номер группы", text: $text)
            #endif
            ForEach(results) { group in
                Button(group.name) {
                    store.add(group)
                    dismiss()
                }
            }
        }
        .overlay {
            if isSearching {
                ProgressView()
            } else if searchFailed {
                ContentUnavailableView("Не удалось найти группы", systemImage: "wifi.exclamationmark")
            } else if !text.isEmpty && results.isEmpty {
                ContentUnavailableView("Группы не найдены", systemImage: "magnifyingglass")
            }
        }
        .navigationTitle("Добавить группу")
        #if os(iOS)
        .searchable(text: $text, prompt: "Номер группы")
        #endif
        .task(id: text) {
            guard !text.isEmpty else {
                results = []
                searchFailed = false
                return
            }
            isSearching = true
            searchFailed = false
            do {
                results = try await client.searchGroups(prefix: text)
            } catch is CancellationError {
            } catch {
                if !Task.isCancelled {
                    results = []
                    searchFailed = true
                }
            }
            if !Task.isCancelled { isSearching = false }
        }
    }
}
