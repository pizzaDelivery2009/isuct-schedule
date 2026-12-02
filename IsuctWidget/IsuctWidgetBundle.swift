import SwiftUI
import WidgetKit

@main
struct IsuctWidgetBundle: WidgetBundle {
    var body: some Widget {
        TodayWidget()
    }
}

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "IsuctTodayWidget", provider: TodayProvider()) { entry in
            TodayWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Занятия сегодня")
        .description("Расписание выбранной группы на сегодня.")
        .supportedFamilies([.systemMedium, .accessoryRectangular])
    }
}
