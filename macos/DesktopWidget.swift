import AppKit
import SwiftUI

@MainActor
final class DesktopWidget: ObservableObject {
    @Published private(set) var visible = false
    private var panel: NSPanel?
    private var configured = false
    private let hiddenKey = "hideDesktopWidget"

    func configure(store: Workspace, open: @escaping (SectionName) -> Void) {
        guard !configured else { return }
        configured = true
        let size = NSSize(width: 340, height: 486)
        let screen = NSScreen.main?.visibleFrame ?? .zero
        let frame = NSRect(x: screen.maxX - size.width - 24, y: screen.maxY - size.height - 24,
                           width: size.width, height: size.height)
        let window = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                             backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.hidesOnDeactivate = false
        window.isMovableByWindowBackground = true
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        window.identifier = NSUserInterfaceItemIdentifier("WorkstationDesktopWidget")
        window.title = "Workstation Desktop Widget"
        window.setFrameAutosaveName("WorkstationDesktopPosition")
        if !NSScreen.screens.contains(where: { $0.visibleFrame.intersects(window.frame) }) {
            window.setFrameOrigin(frame.origin)
        }
        window.contentView = NSHostingView(rootView: WidgetContent(store: store, open: open,
            hide: { [weak self] in self?.toggle() }).frame(width: size.width, height: size.height))
        panel = window
        if !UserDefaults.standard.bool(forKey: hiddenKey) { toggle() }
    }

    func toggle() {
        guard let panel else { return }
        visible.toggle()
        if visible { panel.orderFrontRegardless() } else { panel.orderOut(nil) }
        UserDefaults.standard.set(!visible, forKey: hiddenKey)
    }
}

private struct DragHandle: NSViewRepresentable {
    final class Handle: NSView {
        override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    }
    func makeNSView(context: Context) -> Handle { Handle() }
    func updateNSView(_ nsView: Handle, context: Context) {}
}

private struct WidgetContent: View {
    @ObservedObject var store: Workspace
    let open: (SectionName) -> Void
    let hide: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 30, height: 30)
                Text("Workstation").font(.headline)
                DragHandle().frame(height: 26).help("Drag to move")
                Button { open(.projects) } label: { Image(systemName: "arrow.up.right.square") }
                    .help("Open Workstation")
                Button(action: hide) { Image(systemName: "xmark") }.help("Hide desktop widget")
            }
            if store.ready {
                timer
                projects
                Divider()
                tasks
            } else {
                Button("Open Workstation to check data") { open(.projects) }
                Spacer()
            }
        }
        .buttonStyle(.plain).padding(17)
        .background(Color(red: 0.09, green: 0.1, blue: 0.13).opacity(0.96),
                    in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .environment(\.colorScheme, .dark)
        .onChange(of: store.error) { _, error in if error != nil { open(.projects) } }
    }

    private var timer: some View {
        HStack {
            Button { open(.timer) } label: {
                VStack(alignment: .leading, spacing: 3) {
                    Text("SESSION").font(.caption2.bold()).foregroundStyle(.secondary)
                    if let start = store.log.running_since {
                        Text(Date(timeIntervalSince1970: start), style: .timer)
                            .font(.title2.bold()).monospacedDigit()
                    } else {
                        Text("0:00:00").font(.title2.bold()).monospacedDigit()
                    }
                }
            }
            Spacer()
            Button { store.toggleTimer() } label: {
                Text(store.log.running_since == nil ? "Start" : "Stop")
                    .fontWeight(.semibold).padding(.horizontal, 16).padding(.vertical, 7)
                    .background(store.log.running_since == nil ? Color.blue : Color.red, in: Capsule())
            }
        }.padding(12).background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))
    }

    private var projects: some View {
        let active = store.projects.filter { $0.status == .active }
        return VStack(alignment: .leading, spacing: 8) {
            Button("Active projects  ·  \(active.count)") { open(.projects) }.font(.headline)
            ScrollView {
                VStack(alignment: .leading, spacing: 11) {
                    if active.isEmpty { Text("No active projects").foregroundStyle(.secondary) }
                    ForEach(Array(active.enumerated()), id: \.offset) { _, project in
                        HStack {
                            Button { open(.projects) } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(project.name).fontWeight(.medium)
                                    if let step = project.next_step, !step.isEmpty {
                                        Text(step).font(.caption).foregroundStyle(.secondary)
                                    }
                                }.lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                            }
                            Button { store.open(URL(fileURLWithPath: project.path)) } label: {
                                Image(systemName: "folder").foregroundStyle(.cyan)
                            }.help("Open in Finder")
                            Menu {
                                Button("VS Code") { store.open(URL(fileURLWithPath: project.path), app: "Visual Studio Code") }
                                Button("Terminal") { store.open(URL(fileURLWithPath: project.path), app: "Terminal") }
                                Button("Claude") { store.open(project.claudeURL, app: "Claude") }
                                if let url = project.website { Button("Webpage") { store.open(url) } }
                                if let url = project.notes { Button("Obsidian") { store.open(url) } }
                            } label: { Image(systemName: "ellipsis.circle") }
                            .menuStyle(.borderlessButton).fixedSize()
                        }
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
        }.frame(height: 164)
    }

    private var tasks: some View {
        let pending = store.todos.enumerated().filter { !$0.element.done }
        return VStack(alignment: .leading, spacing: 8) {
            Button("To-do  ·  \(pending.count)") { open(.todo) }.font(.headline)
            ScrollView {
                VStack(alignment: .leading, spacing: 9) {
                    if pending.isEmpty { Text("All caught up").foregroundStyle(.secondary) }
                    ForEach(pending, id: \.offset) { index, task in
                        Button { store.tasks { $0[index].done = true } } label: {
                            Label(task.text, systemImage: "circle").lineLimit(1)
                        }.help("Mark complete")
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}
