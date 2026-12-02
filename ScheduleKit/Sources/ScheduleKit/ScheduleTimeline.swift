import Foundation

public enum ScheduleTimeline {
    public static func entryDates(
        lessons: [Lesson],
        now: Date,
        calendar: Calendar = .current
    ) -> [Date] {
        let startOfDay = calendar.startOfDay(for: now)
        let midnight = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
        let boundaries = lessons.flatMap { lesson -> [Date] in
            [lesson.starts, lesson.ends].compactMap { time in
                let components = calendar.dateComponents([.hour, .minute], from: time)
                return calendar.date(bySettingHour: components.hour!, minute: components.minute!, second: 0, of: now)
            }
        }
        return Array(Set([now, midnight] + boundaries.filter { $0 > now && $0 < midnight })).sorted()
    }
}
