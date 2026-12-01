import SwiftUI

struct RootView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("Группы") {
                    Text("Группы не добавлены")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Расписание ИГХТУ")
        }
    }
}
