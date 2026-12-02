import Foundation

public struct Group: Codable, Identifiable, Hashable {
    public let id: Int
    public let name: String

    public init(id: Int, name: String) {
        self.id = id
        self.name = name
    }
}

public struct ScheduleData {
    public let lessons: [Lesson]
    public let currentWeek: Int?

    public init(lessons: [Lesson], currentWeek: Int? = nil) {
        self.lessons = lessons
        self.currentWeek = currentWeek
    }
}

public enum LessonKind: String, Codable, CaseIterable {
    case lecture = "лк."
    case practice = "пр.з."
    case lab = "лаб."
}

public struct Lesson: Codable, Identifiable, Hashable {
    public var id: UUID
    public let week: Int
    public let weekday: Int
    public let starts: Date
    public let ends: Date
    public let title: String
    public let kind: LessonKind?
    public let room: String?
    public let from: Date
    public let to: Date

    public init(
        id: UUID = UUID(),
        week: Int,
        weekday: Int,
        starts: Date,
        ends: Date,
        title: String,
        kind: LessonKind?,
        room: String?,
        from: Date,
        to: Date
    ) {
        self.id = id
        self.week = week
        self.weekday = weekday
        self.starts = starts
        self.ends = ends
        self.title = title
        self.kind = kind
        self.room = room
        self.from = from
        self.to = to
    }

    public func happens(on date: Date, calendar: Calendar = .current) -> Bool {
        let day = calendar.startOfDay(for: date)
        guard calendar.startOfDay(for: from) <= day, day <= calendar.startOfDay(for: to) else {
            return false
        }
        let lessonWeekday = (calendar.component(.weekday, from: date) + 5) % 7 + 1
        return weekday == lessonWeekday
    }
}

public extension Lesson {
    var timeText: String {
        let calendar = Calendar.current
        let start = calendar.dateComponents([.hour, .minute], from: starts)
        let end = calendar.dateComponents([.hour, .minute], from: ends)
        return String(format: "%02d:%02d–%02d:%02d", start.hour ?? 0, start.minute ?? 0, end.hour ?? 0, end.minute ?? 0)
    }

    var kindRoomText: String {
        [kind?.rawValue, room].compactMap { $0 }.joined(separator: " ")
    }
}

extension DateFormatter {
    static let scheduleDay: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "dd.MM.yyyy"
        return formatter
    }()
}
