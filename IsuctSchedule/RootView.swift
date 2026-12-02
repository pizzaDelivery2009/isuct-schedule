import ScheduleKit
import SwiftUI
import WidgetKit

struct RootView: View {
    @StateObject private var store = ScheduleStore(
        storage: UserDefaults(suiteName: ScheduleStorage.appGroupID) ?? .standard
    )
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if store.lastError != nil {
                    Text("Не удалось обновить (показано сохранённое)")
                        .font(.footnote)
                        .frame(maxWidth: .infinity)
                        .padding(8)
                        .background(.yellow.opacity(0.25))
                }
                GroupsListView(store: store)
            }
        }
        .onChange(of: store.selectedGroupID) { _, _ in
            WidgetCenter.shared.reloadAllTimelines()
        }
        .onChange(of: store.groups) { _, _ in
            WidgetCenter.shared.reloadAllTimelines()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task {
                    await store.refresh()
                    WidgetCenter.shared.reloadAllTimelines()
                }
            }
        }
    }
}
