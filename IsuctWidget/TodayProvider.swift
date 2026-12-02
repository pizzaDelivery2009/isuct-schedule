import ScheduleKit
import WidgetKit

struct TodayEntry: TimelineEntry {
    let date: Date
    let group: ScheduleKit.Group?
    let lessons: [Lesson]
}

struct TodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayEntry {
        let now = Date()
        let lesson = Lesson(
            week: 1,
            weekday: 1,
            starts: now,
            ends: now.addingTimeInterval(5_700),
            title: "Математика",
            kind: .lecture,
            room: "А101",
            from: now,
            to: now
        )
        return TodayEntry(date: now, group: ScheduleKit.Group(id: 0, name: "2/25"), lessons: [lesson])
    }

    func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
        Task { @MainActor in
            completion(Self.entry(store: Self.makeStore()))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
        Task { @MainActor in
            let store = Self.makeStore()
            await store.refreshSelected()
            let now = Date()
            let dates = ScheduleTimeline.entryDates(
                lessons: Self.entry(store: store, date: now).lessons,
                now: now
            )
            let entries = dates.map { Self.entry(store: store, date: $0) }
            completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(4 * 3_600))))
        }
    }

    @MainActor
    private static func makeStore() -> ScheduleStore {
        ScheduleStore(
            storage: UserDefaults(suiteName: ScheduleStorage.appGroupID) ?? .standard,
            requestTimeout: 10
        )
    }

    @MainActor
    private static func entry(store: ScheduleStore, date: Date = .now) -> TodayEntry {
        let group = store.groups.first { $0.id == store.selectedGroupID }
        return TodayEntry(
            date: date,
            group: group,
            lessons: group.map { store.lessonsToday(for: $0.id, date: date) } ?? []
        )
    }
}
