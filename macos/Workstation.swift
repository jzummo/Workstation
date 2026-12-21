import SwiftUI
import AppKit
// Refer to the property wrapper directly on Command Line Tools without SwiftUI macros.
typealias LocalState<Value> = SwiftUI.State<Value>

@MainActor
final class Workspace: ObservableObject {
    @Published private(set) var projects: [Project] = []
    @Published private(set) var todos: [Todo] = []
    @Published private(set) var log = TimeLog()
    @Published var error: String?
    @Published var ready = false
    let files = Files(folder: URL.applicationSupportDirectory.appending(path: "Workstation"))

    init() { reload() }

    func reload() {
        do {
            projects = try files.load("projects.json", fallback: [Project]())
            todos = try files.load("todos.json", fallback: [Todo]())
            log = try files.load("timelog.json", fallback: TimeLog())
            ready = true
        } catch {
            ready = false
            self.error = "Could not read Workstation data. Your files were left untouched. " + error.localizedDescription
        }
    }

    @discardableResult
    func edit<T: Codable>(_ key: ReferenceWritableKeyPath<Workspace, T>, file: String,
                          _ change: (inout T) -> Void) -> Bool {
        guard ready else { return false }
        var value = self[keyPath: key]
        change(&value)
        do {
            try files.save(value, as: file)
            self[keyPath: key] = value
            return true
        } catch {
            self.error = error.localizedDescription
            return false
        }
    }

    @discardableResult
    func projects(_ change: (inout [Project]) -> Void) -> Bool {
        edit(\.projects, file: "projects.json", change)
    }

    func tasks(_ change: (inout [Todo]) -> Void) {
        edit(\.todos, file: "todos.json", change)
    }

    func toggleTimer() {
        edit(\.log, file: "timelog.json") { $0.toggle(at: Date()) }
    }

    func open(_ target: URL, app: String? = nil) {
        if target.isFileURL && !FileManager.default.fileExists(atPath: target.path) {
            error = "Folder unavailable. Check the path in Edit."
            return
        }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        process.arguments = (app.map { ["-a", $0] } ?? []) + [target.isFileURL ? target.path : target.absoluteString]
        process.terminationHandler = { result in
            if result.terminationStatus != 0 {
                Task { @MainActor in self.error = "Could not open the target. Check the app or link." }
            }
        }
        do { try process.run() } catch { self.error = error.localizedDescription }
    }
}

enum SectionName: String, CaseIterable {
    case projects = "Projects", timer = "Timer", todo = "To-Do List"
    var icon: String {
        switch self {
        case .projects: return "square.grid.2x2"
        case .timer: return "timer"
        case .todo: return "checklist"
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}

@main
struct Workstation: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var widget = DesktopWidget()
    @Environment(\.openWindow) private var openWindow
    @StateObject private var store = Workspace()
    @LocalState private var tab = SectionName.projects

    var body: some Scene {
        Window("Workstation", id: "main") {
            VStack(spacing: 0) {
                if store.ready {
                    switch tab {
                    case .projects: Projects()
                    case .timer: TimerView()
                    case .todo: Todos()
                    }
                } else {
                    Button("Retry loading files") { store.reload() }
                }
            }
            .frame(minWidth: 700, maxWidth: .infinity, minHeight: 500, maxHeight: .infinity)
            .background(Color(red: 0.06, green: 0.067, blue: 0.085))
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Picker("Section", selection: $tab) {
                        ForEach(SectionName.allCases, id: \.self) { section in
                            Label(section.rawValue, systemImage: section.icon).tag(section)
                        }
                    }.pickerStyle(.segmented).labelStyle(.titleAndIcon).labelsHidden().frame(width: 360)
                }
            }
            .onAppear {
                widget.configure(store: store) { section in
                    tab = section
                    openWindow(id: "main")
                    NSApp.activate(ignoringOtherApps: true)
                }
            }
            .environmentObject(store)
            .preferredColorScheme(.dark)
            .alert("Workstation", isPresented: Binding(get: { store.error != nil },
                set: { if !$0 { store.error = nil } })) { Button("OK") {} }
                message: { Text(store.error ?? "") }
        }
        .defaultSize(width: 1110, height: 740)
        .commands {
            CommandMenu("Navigate") {
                Button("Projects") { tab = .projects }.keyboardShortcut("1")
                Button("Timer") { tab = .timer }.keyboardShortcut("2")
                Button("To-Do List") { tab = .todo }.keyboardShortcut("3")
                Divider()
                Button(widget.visible ? "Hide Desktop Widget" : "Show Desktop Widget") {
                    widget.toggle()
                }.keyboardShortcut("d", modifiers: [.command, .shift])
                Button("Show Data Folder") {
                    try? FileManager.default.createDirectory(at: store.files.folder, withIntermediateDirectories: true)
                    NSWorkspace.shared.open(store.files.folder)
                }
            }
        }
    }
}
