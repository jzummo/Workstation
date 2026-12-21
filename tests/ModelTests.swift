import Foundation

@main
struct ModelTests {
    static func main() throws {
        let fm = FileManager.default
        let temporary = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at: temporary) }
        let files = Files(folder: temporary)
        let source = CommandLine.arguments.dropFirst().first.map { URL(fileURLWithPath: $0) }
        let sample = URL(fileURLWithPath: "examples/projects.example.json")
        let input = source?.appendingPathComponent("projects.json") ?? sample
        let projects = try JSONDecoder().decode([Project].self, from: Data(contentsOf: input))
        try files.save(projects, as: "projects.json")
        let saved = try files.load("projects.json", fallback: [Project]())
        precondition(projects == saved)
        for status in Status.allCases { precondition(status.next.next.next == status) }

        var cards = [Status.complete, .paused, .active, .paused, .active].map { Project(status: $0) }
        precondition(cards.indicesByStatus == [2, 4, 1, 3, 0])
        let first = cards.indicesByStatus[0]
        cards[first].status = .paused
        precondition(cards.indicesByStatus == [4, 1, 2, 3, 0])
        precondition(cards[0].status == .complete)
        precondition([Project]().indicesByStatus.isEmpty)

        var project = Project(name: "Sample", path: "/tmp/A & B + #")
        let parts = URLComponents(url: project.claudeURL, resolvingAgainstBaseURL: false)
        precondition(parts?.queryItems?.first?.value == project.path)
        for link in ["file:///tmp", "javascript:alert(1)", "https://", "http://a:bad", "https://user@example.org"] {
            project.webpage = link
            precondition(project.website == nil)
        }
        project.webpage = "https://example.org/?a=1&b=2"
        precondition(project.website != nil && project.validationError == nil)
        let tasks = try source.map { try Files(folder: $0).load("todos.json", fallback: [Todo]()) }
            ?? [Todo(text: "Check build", done: true)]
        try files.save(tasks, as: "todos.json")
        let restored = try files.load("todos.json", fallback: [Todo]())
        precondition(restored == tasks)

        let history = try source.map { try Files(folder: $0).load("timelog.json", fallback: TimeLog()) } ?? TimeLog()
        try files.save(history, as: "timelog.json")
        let recovered = try files.load("timelog.json", fallback: TimeLog())
        precondition(recovered == history)
        let midnight = TimeLog.calendar.startOfDay(for: Date())
        var log = TimeLog()
        log.toggle(at: midnight.addingTimeInterval(-60))
        log.toggle(at: midnight.addingTimeInterval(120))
        precondition(log.days[TimeLog.key(midnight)] == 120)
        precondition(log.days[TimeLog.key(midnight.addingTimeInterval(-60))] == 60)
        precondition(log.running_since == nil)
        try Data("invalid".utf8).write(to: temporary.appendingPathComponent("projects.json"))
        do {
            _ = try files.load("projects.json", fallback: [Project]())
            fatalError("Corrupt data must not be replaced")
        } catch is DecodingError {}
        print("Passed project, link, task, timer and storage tests.")
    }
}
