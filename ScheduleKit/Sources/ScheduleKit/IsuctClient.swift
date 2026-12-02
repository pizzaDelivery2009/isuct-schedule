import Foundation

public actor IsuctClient {
    private let session: URLSession
    private let baseURL = URL(string: "https://www.isuct.ru")!

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public init(requestTimeout: TimeInterval) {
        self.session = Self.makeSession(requestTimeout: requestTimeout)
    }

    nonisolated static func makeSession(requestTimeout: TimeInterval) -> URLSession {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = requestTimeout
        configuration.timeoutIntervalForResource = requestTimeout
        return URLSession(configuration: configuration)
    }

    public enum ClientError: Error {
        case badResponse
        case noFormBuildId
        case noScheduleData
    }

    public func searchGroups(prefix: String) async throws -> [Group] {
        guard !prefix.isEmpty else { return [] }
        var request = URLRequest(url: baseURL.appendingPathComponent("student/schedule/currentstudentsgroups"))
        request.httpMethod = "POST"
        request.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
        request.setValue("application/x-www-form-urlencoded; charset=UTF-8", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data("search=\(Self.formEscape(prefix))".utf8)
        let (data, response) = try await session.data(for: request)
        try Self.validate(response)
        return try ScheduleParser.parseGroups(jsonData: data)
    }

    public func fetchSchedule(group: Group) async throws -> ScheduleData {
        for attempt in 0..<2 {
            let buildID = try await fetchFormBuildID()
            var request = URLRequest(url: baseURL.appendingPathComponent("system/ajax"))
            request.httpMethod = "POST"
            request.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
            request.setValue("application/x-www-form-urlencoded; charset=UTF-8", forHTTPHeaderField: "Content-Type")

            let fields = [
                ("form_build_id", buildID),
                ("form_id", "studschedule_form"),
                ("type", "currentstudentsgroups"),
                ("idgr", group.name),
                ("idgrid", String(group.id)),
                ("op", "Показать расписание"),
                ("_triggering_element_name", "op"),
                ("_triggering_element_value", "Показать расписание")
            ]
            request.httpBody = Data(fields.map { "\(Self.formEscape($0))=\(Self.formEscape($1))" }.joined(separator: "&").utf8)

            let (data, response) = try await session.data(for: request)
            try Self.validate(response)
            if let html = try Self.scheduleHTML(from: data) {
                return try ScheduleParser.parseSchedule(html: html)
            }
            if attempt == 1 { throw ClientError.noScheduleData }
        }
        throw ClientError.noScheduleData
    }

    private func fetchFormBuildID() async throws -> String {
        var request = URLRequest(url: baseURL.appendingPathComponent("student/schedule"))
        request.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await session.data(for: request)
        try Self.validate(response)
        guard let html = String(data: data, encoding: .utf8) else { throw ClientError.badResponse }
        let expression = try NSRegularExpression(pattern: #"form_build_id" value="(form-[^"]+)""#)
        let range = NSRange(html.startIndex..., in: html)
        guard let match = expression.matches(in: html, range: range).last,
              let idRange = Range(match.range(at: 1), in: html) else {
            throw ClientError.noFormBuildId
        }
        return String(html[idRange])
    }

    private static func scheduleHTML(from data: Data) throws -> String? {
        guard let raw = String(data: data, encoding: .utf8) else { throw ClientError.badResponse }
        let json = raw.replacingOccurrences(of: "\u{FEFF}", with: "")
        let commands = try JSONSerialization.jsonObject(with: Data(json.utf8)) as? [[String: Any]] ?? []
        return commands.first { $0["command"] as? String == "insert" }?["data"] as? String
    }

    private static func validate(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw ClientError.badResponse
        }
    }

    private static func formEscape(_ value: String) -> String {
        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        return value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
    }
}
