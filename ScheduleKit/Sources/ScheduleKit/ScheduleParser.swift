import Foundation
import SwiftSoup

public enum ScheduleParserError: Error {
    case missingScheduleTable
}

public enum ScheduleParser {
    private static let dateRangeExpression = try! NSRegularExpression(
        pattern: #"с (\d{2}\.\d{2}\.\d{4}) по (\d{2}\.\d{2}\.\d{4})"#
    )
    private static let kindExpression = try! NSRegularExpression(pattern: #"лк\.|пр\.з\.|лаб\."#)
    private static let breakExpression = try! NSRegularExpression(pattern: #"<br\s*/?>"#, options: .caseInsensitive)

    public static func parseSchedule(html: String) throws -> ScheduleData {
        let document = try SwiftSoup.parse(html)
        guard let table = try document.select("table.schedule").first() else {
            throw ScheduleParserError.missingScheduleTable
        }
        var currentWeek: Int?
        var highlightedWeek: Int?
        var lessons: [Lesson] = []

        for row in try table.select("tr") {
            let cells = row.children().filter { $0.tagName() == "td" }
            guard let timeIndex = cells.firstIndex(where: { $0.hasClass("time") }) else { continue }
            let timeText = try cells[timeIndex].text()
            guard timeText.contains("-") else { continue }

            if timeIndex > 0 {
                let weekText = try cells[timeIndex - 1].text().trimmingCharacters(in: .whitespacesAndNewlines)
                if let week = Int(weekText), week == 1 || week == 2 {
                    currentWeek = week
                    if try cells[timeIndex - 1].attr("style").contains("background-color") {
                        highlightedWeek = week
                    }
                }
            }
            guard let week = currentWeek else { continue }

            let times = timeText.split(separator: "-")
            guard times.count == 2 else { continue }

            for (offset, cell) in cells[(timeIndex + 1)...].enumerated() {
                let text = try cell.text().trimmingCharacters(in: .whitespacesAndNewlines)
                guard !text.isEmpty, !text.allSatisfy({ $0 == "\u{00A0}" }) else { continue }
                let cellHTML = try cell.html()
                let parts = splitOnBreaks(cellHTML)
                let titleHTML = parts.first ?? ""
                let titleLine = try SwiftSoup.parseBodyFragment(titleHTML).text()
                    .trimmingCharacters(in: .whitespacesAndNewlines)

                let fullRange = NSRange(text.startIndex..., in: text)
                guard let dateMatch = dateRangeExpression.firstMatch(in: text, range: fullRange),
                      let fromRange = Range(dateMatch.range(at: 1), in: text),
                      let toRange = Range(dateMatch.range(at: 2), in: text),
                      let from = DateFormatter.scheduleDay.date(from: String(text[fromRange])),
                      let to = DateFormatter.scheduleDay.date(from: String(text[toRange])),
                      let starts = parseTime(String(times[0])),
                      let ends = parseTime(String(times[1])) else { continue }

                var title = titleLine
                var kind: LessonKind?
                var room: String?
                let titleRange = NSRange(titleLine.startIndex..., in: titleLine)
                if let kindMatch = kindExpression.firstMatch(in: titleLine, range: titleRange),
                   let markerRange = Range(kindMatch.range, in: titleLine) {
                    kind = LessonKind(rawValue: String(titleLine[markerRange]))
                    title = titleLine[..<markerRange.lowerBound].trimmingCharacters(in: .whitespacesAndNewlines)
                    let roomText = titleLine[markerRange.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
                    room = roomText.allSatisfy { $0 == "-" || $0.isWhitespace } ? nil : roomText
                } else {
                    title = titleLine.replacingOccurrences(of: #"\s*-\s*-\s*-\s*$"#, with: "", options: .regularExpression)
                }

                lessons.append(Lesson(
                    week: week,
                    weekday: offset + 1,
                    starts: starts,
                    ends: ends,
                    title: title,
                    kind: kind,
                    room: room,
                    from: from,
                    to: to
                ))
            }
        }
        return ScheduleData(lessons: lessons, currentWeek: highlightedWeek)
    }

    public static func parseGroups(jsonData: Data) throws -> [Group] {
        guard let raw = String(data: jsonData, encoding: .utf8) else { return [] }
        let json = raw.replacingOccurrences(of: "\u{FEFF}", with: "")
        let data = Data(json.utf8)
        let object = try JSONSerialization.jsonObject(with: data) as? [String: String] ?? [:]
        return object.compactMap { key, name in
            guard let id = key.split(separator: "|").last.flatMap({ Int($0) }) else { return nil }
            return Group(id: id, name: name)
        }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private static func splitOnBreaks(_ html: String) -> [String] {
        let range = NSRange(html.startIndex..., in: html)
        var result: [String] = []
        var end = html.startIndex
        for match in breakExpression.matches(in: html, range: range) {
            guard let matchRange = Range(match.range, in: html) else { continue }
            result.append(String(html[end..<matchRange.lowerBound]))
            end = matchRange.upperBound
        }
        result.append(String(html[end...]))
        return result
    }

    private static func parseTime(_ text: String) -> Date? {
        let parts = text.split(separator: ":")
        guard parts.count == 2, let hour = Int(parts[0]), let minute = Int(parts[1]) else { return nil }
        return Calendar.current.date(from: DateComponents(year: 2000, month: 1, day: 1, hour: hour, minute: minute))
    }
}
