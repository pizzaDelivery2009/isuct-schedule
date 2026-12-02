import ScheduleKit
import SwiftUI

struct WatchRootView: View {
    @StateObject private var store = ScheduleStore(storage: .standard)
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if store.lastError != nil {
                    Text("Не удалось обновить (показано сохранённое)")
                        .font(.caption2)
                        .frame(maxWidth: .infinity)
                        .padding(4)
                        .background(.yellow.opacity(0.25))
                }
                GroupsListView(store: store)
            }
        }
        .environment(\.font, .caption)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await store.refresh() }
            }
        }
    }
}
