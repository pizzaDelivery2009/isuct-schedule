import ScheduleKit
import SwiftUI
import WidgetKit

struct TodayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TodayEntry

    var body: some View {
        switch family {
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.group.map { "\($0.name) · Сегодня" } ?? "Группа не выбрана")
                    .font(.headline)
                if let lesson = nextLesson {
                    Text(lesson.timeText)
                    Text(lesson.title)
                        .lineLimit(2)
                } else {
                    Text("Занятий нет")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        default:
            VStack(alignment: .leading, spacing: 6) {
                Text(entry.group.map { "\($0.name) · Сегодня" } ?? "Группа не выбрана")
                    .font(.headline)
                if entry.lessons.isEmpty {
                    Text("Занятий нет")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(entry.lessons.prefix(4)) { lesson in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(lesson.timeText)
                                .font(.caption.monospacedDigit())
                            VStack(alignment: .leading) {
                                Text(lesson.title)
                                    .font(.caption)
                                    .lineLimit(1)
                                Text(lesson.kindRoomText)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private var nextLesson: Lesson? {
        entry.lessons.first { $0.ends > entry.date } ?? entry.lessons.first
    }
}
