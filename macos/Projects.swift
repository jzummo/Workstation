import SwiftUI
import AppKit

struct Draft: Identifiable {
    let id = UUID()
    var index: Int?
    var project = Project()
}

struct Projects: View {
    @EnvironmentObject var store: Workspace
    @LocalState private var draft: Draft?
    @LocalState private var deletion: Int?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    Text("Projects").font(.largeTitle.bold())
                    Spacer()
                    Button { draft = Draft() } label: { Label("New Project", systemImage: "plus") }
                        .buttonStyle(.borderedProminent).keyboardShortcut("n")
                }
                if store.projects.isEmpty {
                    Text("Add a project to keep its folder, next action and shortcuts together.")
                        .foregroundStyle(.secondary)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 310), spacing: 16)], spacing: 16) {
                    ForEach(Array(store.projects.enumerated()), id: \.offset) { i, project in
                        card(project, i)
                    }
                }
            }.padding(30)
        }
        .sheet(item: $draft) { Editor(draft: $0) }
        .alert("Remove this project?", isPresented: Binding(get: { deletion != nil },
            set: { if !$0 { deletion = nil } }), presenting: deletion) { i in
            Button("Remove", role: .destructive) { store.projects { $0.remove(at: i) } }
            Button("Cancel", role: .cancel) {}
        } message: { _ in Text("The project folder and its files will stay on your Mac.") }
    }

    func card(_ p: Project, _ index: Int) -> some View {
        let folder = URL(fileURLWithPath: p.path, isDirectory: true)
        let color: Color = p.status == .active ? .green : p.status == .paused ? .yellow : .gray
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(p.name).font(.title3.bold()).lineLimit(1).help(p.name)
                Spacer()
                Button { store.projects { $0[index].status = p.status.next } } label: {
                    Text(p.status.label.uppercased()).font(.caption.bold()).foregroundStyle(color)
                        .padding(.horizontal, 9).padding(.vertical, 5)
                        .background(color.opacity(0.16), in: Capsule())
                }.buttonStyle(.plain).help("Change to " + p.status.next.label)
            }
            Text((p.next_step ?? "").isEmpty ? "No next action set" : p.next_step!)
                .foregroundStyle(.secondary).lineLimit(2, reservesSpace: true)
            Text(p.path).font(.caption.monospaced()).foregroundStyle(.secondary)
                .lineLimit(1).truncationMode(.middle).help(p.path)
            HStack {
                Button("Finder") { store.open(folder) }
                Button("VS Code") { store.open(folder, app: "Visual Studio Code") }
                Button("Terminal") { store.open(folder, app: "Terminal") }
            }
            HStack {
                Button("Open in Claude") {
                    guard FileManager.default.fileExists(atPath: p.path) else {
                        store.error = "Check the project folder in Edit."
                        return
                    }
                    store.open(p.claudeURL, app: "Claude")
                }
                if let url = p.website { Button("Open in Webpage") { store.open(url) } }
            }
            Divider()
            HStack {
                Button("Edit") { draft = Draft(index: index, project: p) }
                if let notes = p.notes { Button("Obsidian") { store.open(notes) } }
                Spacer()
                Button { deletion = index } label: { Image(systemName: "trash").foregroundStyle(.red) }
                    .help("Remove project")
            }
        }.padding(18).background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 14))
    }
}

struct Editor: View {
    @EnvironmentObject var store: Workspace
    @Environment(\.dismiss) var dismiss
    @LocalState var draft: Draft

    func field(_ key: WritableKeyPath<Project, String?>) -> Binding<String> {
        Binding(get: { draft.project[keyPath: key] ?? "" }, set: { draft.project[keyPath: key] = $0 })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(draft.index == nil ? "New Project" : "Edit Project").font(.title2.bold())
            Form {
                TextField("Name", text: $draft.project.name)
                Picker("Status", selection: $draft.project.status) {
                    ForEach(Status.allCases, id: \.self) { Text($0.label).tag($0) }
                }
                TextField("Next action", text: field(\.next_step))
                HStack {
                    TextField("Folder", text: $draft.project.path)
                    Button("Choose…") {
                        let picker = NSOpenPanel()
                        picker.canChooseDirectories = true
                        picker.canChooseFiles = false
                        if picker.runModal() == .OK, let url = picker.url { draft.project.path = url.path }
                    }
                }
                TextField("Webpage", text: field(\.webpage), prompt: Text("https://example.com (optional)"))
                TextField("Obsidian URI", text: field(\.obsidian_uri), prompt: Text("obsidian://open?... (optional)"))
            }.textFieldStyle(.roundedBorder)
            if let issue = draft.project.validationError { Text(issue).foregroundStyle(.secondary) }
            if let issue = store.error { Text(issue).foregroundStyle(.red) }
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save") {
                    let saved = store.projects { list in
                        if let i = draft.index { list[i] = draft.project }
                        else { list.insert(draft.project, at: 0) }
                    }
                    if saved { dismiss() }
                }.keyboardShortcut(.defaultAction).disabled(draft.project.validationError != nil)
            }
        }.padding(24).frame(width: 510)
    }
}
