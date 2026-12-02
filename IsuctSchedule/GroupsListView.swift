import ScheduleKit
import SwiftUI

struct GroupsListView: View {
    @ObservedObject var store: ScheduleStore
    @State private var isSearching = false

    var body: some View {
        Group {
            if store.groups.isEmpty {
                ContentUnavailableView("Нет групп", systemImage: "calendar", description: Text("Добавьте первую (+)"))
            } else {
                List {
                    ForEach(store.groups) { group in
                        NavigationLink(group.name) {
                            ScheduleView(store: store, group: group)
                        }
                    }
                    .onDelete { offsets in
                        offsets.map { store.groups[$0] }.forEach(store.remove)
                    }
                }
            }
        }
        .navigationTitle("Расписание ИГХТУ")
        .toolbar {
            #if os(watchOS)
            ToolbarItem(placement: .topBarTrailing) { addButton }
            #else
            addButton
            #endif
        }
        .sheet(isPresented: $isSearching) {
            NavigationStack {
                GroupSearchView(store: store)
            }
        }
    }

    private var addButton: some View {
        Button {
            isSearching = true
        } label: {
            Image(systemName: "plus")
        }
        .accessibilityLabel("Добавить группу")
    }
}
