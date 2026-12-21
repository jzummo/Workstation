import Foundation

enum Status: String, Codable, CaseIterable {
    case active = "Active", paused = "Paused", complete = "Done"
    var label: String { self == .complete ? "Complete" : rawValue }
    var next: Status {
        switch self {
        case .active: return .paused
        case .paused: return .complete
        case .complete: return .active
        }
    }
}

extension Array where Element == Project {
    // Keep the original indices for card actions and preserve order within each status.
    var indicesByStatus: [Int] {
        Status.allCases.flatMap { status in
            indices.filter { self[$0].status == status }
        }
    }
}

struct Project: Codable, Equatable {
    var name = ""
    var status = Status.active
    var next_step: String?
    var path = ""
    var obsidian_uri: String?
    var webpage: String?

    var website: URL? {
        guard let webpage, !webpage.contains("\\"), !webpage.contains(where: { $0.isWhitespace }),
              let url = URL(string: webpage), ["http", "https"].contains(url.scheme?.lowercased()),
              let host = url.host, !host.isEmpty, url.user == nil, url.password == nil,
              (1...65535).contains(url.port ?? 443) else { return nil }
        return url
    }

    var notes: URL? {
        guard let uri = obsidian_uri, uri.hasPrefix("obsidian://open?") else { return nil }
        return URL(string: uri)
    }

    var validationError: String? {
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "Enter a project name." }
        if !path.hasPrefix("/") { return "Choose a folder or enter an absolute path." }
        if !(webpage ?? "").isEmpty && website == nil { return "Use an http:// or https:// webpage." }
        if !(obsidian_uri ?? "").isEmpty && notes == nil { return "Use an obsidian://open? link." }
        return nil
    }

    var claudeURL: URL {
        var link = URLComponents()
        link.scheme = "claude"
        link.host = "code"
        link.path = "/new"
        link.queryItems = [URLQueryItem(name: "folder", value: path)]
        link.percentEncodedQuery = link.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        return link.url!
    }
}

struct Todo: Codable, Equatable {
    var text: String
    var done = false
}

struct TimeLog: Codable, Equatable {
    var days: [String: Double] = [:]
    var running_since: Double?

    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }

    static func key(_ date: Date) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    mutating func toggle(at now: Date) {
        guard let start = running_since else {
            running_since = now.timeIntervalSince1970
            return
        }
        var cursor = Date(timeIntervalSince1970: start)
        let calendar = Self.calendar
        while cursor < now {
            guard let day = calendar.dateInterval(of: .day, for: cursor), day.end > cursor else { break }
            let end = min(day.end, now)
            days[Self.key(cursor), default: 0] += end.timeIntervalSince(cursor)
            cursor = end
        }
        running_since = nil
    }
}

struct Files {
    let folder: URL

    func load<T: Decodable>(_ name: String, fallback: T) throws -> T {
        let file = folder.appendingPathComponent(name)
        guard FileManager.default.fileExists(atPath: file.path) else { return fallback }
        return try JSONDecoder().decode(T.self, from: Data(contentsOf: file))
    }

    func save<T: Encodable>(_ value: T, as name: String) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o700])
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        try encoder.encode(value).write(to: folder.appendingPathComponent(name), options: .atomic)
    }
}
