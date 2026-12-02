import Combine
import Foundation

public enum ScheduleStorage {
    public static let appGroupID = "group.ru.pizzadelivery2009.isuctschedule"
}

@MainActor
public final class ScheduleStore: ObservableObject {
    @Published public private(set) var groups: [Group] = []
    @Published public private(set) var lessons: [Group.ID: [Lesson]] = [:]
    @Published public private(set) var selectedGroupID: Group.ID?
    @Published public private(set) var lastError: String?

    private let storage: UserDefaults
    private let fetchSchedule: @Sendable (Group) async throws -> ScheduleData

    public convenience init(storage: UserDefaults, requestTimeout: TimeInterval = 60) {
        let client = IsuctClient(requestTimeout: requestTimeout)
        self.init(storage: storage) { group in
            try await client.fetchSchedule(group: group)
        }
    }

    init(storage: UserDefaults, fetchSchedule: @escaping @Sendable (Group) async throws -> ScheduleData) {
        self.storage = storage
        self.fetchSchedule = fetchSchedule
        if let data = storage.data(forKey: "groups") {
            groups = (try? Self.decoder.decode([Group].self, from: data)) ?? []
        }
        selectedGroupID = storage.object(forKey: "selectedGroupID") as? Int
        for group in groups {
            guard let data = storage.data(forKey: "lessons.\(group.id)") else { continue }
            lessons[group.id] = try? Self.decoder.decode([Lesson].self, from: data)
        }
    }

    public func add(_ group: Group) {
        guard !groups.contains(group) else { return }
        groups.append(group)
        saveGroups()
    }

    public func remove(_ group: Group) {
        groups.removeAll { $0.id == group.id }
        lessons[group.id] = nil
        storage.removeObject(forKey: "lessons.\(group.id)")
        if selectedGroupID == group.id {
            selectedGroupID = nil
            storage.removeObject(forKey: "selectedGroupID")
        }
        saveGroups()
    }

    public func select(_ group: Group) {
        selectedGroupID = group.id
        storage.set(group.id, forKey: "selectedGroupID")
    }

    public func selectAndRefresh(_ group: Group) async {
        select(group)
        await refreshSelected()
    }

    public func lessonsToday(for groupID: Group.ID, date: Date = .now) -> [Lesson] {
        let week = currentWeek(on: date)
        return (lessons[groupID] ?? []).filter {
            $0.happens(on: date) && (week == nil || $0.week == week)
        }.sorted { $0.starts < $1.starts }
    }

    public func currentWeek(on date: Date = .now, calendar: Calendar = .current) -> Int? {
        if let monday = storage.object(forKey: "weekAnchorMonday") as? Date {
            let week = storage.integer(forKey: "weekAnchorWeek")
            return Self.week(on: date, anchorMonday: monday, anchorWeek: week, calendar: calendar)
        }
        let all = lessons.values.flatMap { $0 }
        guard let lesson = all.min(by: { $0.from < $1.from }) else { return nil }
        return Self.week(on: date, anchorMonday: Self.monday(of: lesson.from, calendar: calendar), anchorWeek: lesson.week, calendar: calendar)
    }

    private static func monday(of date: Date, calendar: Calendar) -> Date {
        let day = calendar.startOfDay(for: date)
        let offset = (calendar.component(.weekday, from: day) + 5) % 7
        return calendar.date(byAdding: .day, value: -offset, to: day)!
    }

    private static func week(on date: Date, anchorMonday: Date, anchorWeek: Int, calendar: Calendar) -> Int {
        let monday = monday(of: date, calendar: calendar)
        let days = calendar.dateComponents([.day], from: anchorMonday, to: monday).day ?? 0
        let offset = ((days / 7) % 2 + 2) % 2
        return (offset + anchorWeek - 1) % 2 + 1
    }

    public func refresh() async {
        await refresh(groups)
    }

    public func refreshSelected() async {
        guard let id = selectedGroupID, let group = groups.first(where: { $0.id == id }) else { return }
        await refresh([group])
    }

    private func refresh(_ groups: [Group]) async {
        lastError = nil
        for group in groups {
            do {
                let data = try await fetchSchedule(group)
                lessons[group.id] = data.lessons
                if let data = try? Self.encoder.encode(lessons[group.id]) {
                    storage.set(data, forKey: "lessons.\(group.id)")
                }
                if let week = data.currentWeek {
                    saveAnchor(monday: Self.monday(of: Date(), calendar: .current), week: week)
                } else if let lesson = data.lessons.min(by: { $0.from < $1.from }) {
                    saveAnchor(monday: Self.monday(of: lesson.from, calendar: .current), week: lesson.week)
                }
            } catch {
                lastError = error.localizedDescription
            }
        }
    }

    private func saveAnchor(monday: Date, week: Int) {
        storage.set(monday, forKey: "weekAnchorMonday")
        storage.set(week, forKey: "weekAnchorWeek")
    }

    private func saveGroups() {
        if let data = try? Self.encoder.encode(groups) {
            storage.set(data, forKey: "groups")
        }
    }

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .formatted(.scheduleDateTime)
        return encoder
    }()

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .formatted(.scheduleDateTime)
        return decoder
    }()
}

extension DateFormatter {
    static let scheduleDateTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "dd.MM.yyyy HH:mm"
        return formatter
    }()
}
