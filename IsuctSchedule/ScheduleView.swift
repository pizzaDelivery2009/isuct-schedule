import ScheduleKit
import SwiftUI

struct ScheduleView: View {
    @ObservedObject var store: ScheduleStore
    let group: ScheduleKit.Group
    @State private var week = 1
    private let weekdays = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб"]

    var body: some View {
        List {
            #if os(watchOS)
            Picker("Неделя", selection: $week) {
                Text(weekTitle(1)).tag(1)
                Text(weekTitle(2)).tag(2)
            }
            #endif
            let today = store.lessonsToday(for: group.id)
            if !today.isEmpty {
                Section("Сегодня") {
                    ForEach(today) { lesson in
                        LessonRow(lesson: lesson)
                    }
                }
            }
            ForEach(1...6, id: \.self) { day in
                Section(weekdays[day - 1]) {
                    let lessons = (store.lessons[group.id] ?? []).filter {
                        $0.week == week && $0.weekday == day
                    }.sorted { $0.starts < $1.starts }
                    if lessons.isEmpty {
                        Text("В этот день занятий нет")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(lessons) { lesson in
                            LessonRow(lesson: lesson)
                        }
                    }
                }
            }
        }
        .navigationTitle(group.name)
        #if os(iOS)
        .toolbar {
            Picker("Неделя", selection: $week) {
                Text(weekTitle(1)).tag(1)
                Text(weekTitle(2)).tag(2)
            }
            .pickerStyle(.segmented)
            .frame(width: 190)
        }
        #endif
        .task {
            week = store.currentWeek() ?? week
            let initial = week
            await store.selectAndRefresh(group)
            if week == initial {
                week = store.currentWeek() ?? week
            }
        }
    }

    private func weekTitle(_ week: Int) -> String {
        store.currentWeek() == week ? "• \(week) неделя" : "\(week) неделя"
    }
}

private struct LessonRow: View {
    let lesson: Lesson

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(lesson.timeText)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(lesson.title)
                .bold()
            if !lesson.kindRoomText.isEmpty {
                Text(lesson.kindRoomText)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}
