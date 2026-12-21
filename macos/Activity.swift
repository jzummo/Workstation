import SwiftUI

struct Todos: View {
    @EnvironmentObject var store: Workspace
    @LocalState private var text = ""
    var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    func add() {
        guard !trimmed.isEmpty else { return }
        store.tasks { $0.append(Todo(text: trimmed)) }
        if store.error == nil { text = "" }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("To-Do List").font(.largeTitle.bold())
            HStack {
                TextField("Add a task…", text: $text).textFieldStyle(.roundedBorder).onSubmit(add)
                Button("Add", action: add).buttonStyle(.borderedProminent).disabled(trimmed.isEmpty)
            }.controlSize(.large)
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(Array(store.todos.enumerated()), id: \.offset) { i, task in
                        HStack {
                            Toggle(isOn: Binding(get: { task.done }, set: { value in
                                store.tasks { $0[i].done = value }
                            })) {
                                Text(task.text).strikethrough(task.done).opacity(task.done ? 0.5 : 1)
                            }.toggleStyle(.checkbox)
                            Spacer()
                            Button { store.tasks { $0.remove(at: i) } } label: {
                                Image(systemName: "trash").foregroundStyle(.red)
                            }.help("Delete task")
                        }
                        Divider()
                    }
                }
            }
            HStack {
                Text("\(store.todos.filter { !$0.done }.count) remaining").foregroundStyle(.secondary)
                Spacer()
                Button("Clear completed") { store.tasks { $0.removeAll { $0.done } } }
                    .disabled(!store.todos.contains { $0.done })
            }
        }.padding(30).frame(maxWidth: 850)
    }
}

struct TimerView: View {
    @EnvironmentObject var store: Workspace
    var body: some View {
        ScrollView {
            VStack(spacing: 26) {
                Text("Timer").font(.largeTitle.bold()).frame(maxWidth: .infinity, alignment: .leading)
                TimelineView(.periodic(from: .now, by: 1)) { tick in
                    let now = tick.date.timeIntervalSince1970
                    let seconds = max(0, Int(now - (store.log.running_since ?? now)))
                    Text(String(format: "%d:%02d:%02d", seconds/3600, seconds/60%60, seconds%60))
                        .font(.system(size: 68, weight: .medium, design: .rounded)).monospacedDigit()
                }
                Button(store.log.running_since == nil ? "Start" : "Stop") { store.toggleTimer() }
                    .buttonStyle(.borderedProminent).controlSize(.large)
                    .tint(store.log.running_since == nil ? .green : .red)
                Divider()
                TimelineView(.periodic(from: .now, by: 30)) { tick in
                    Activity(log: store.log, now: tick.date)
                }
            }.padding(30)
        }
    }
}

struct Activity: View {
    let values: [Double]
    let dates: [Date]
    let today: Int

    init(log: TimeLog, now: Date) {
        var snapshot = log
        if snapshot.running_since != nil { snapshot.toggle(at: now) }
        let cal = TimeLog.calendar
        let offset = 364 + cal.component(.weekday, from: now) - 1
        today = offset
        let start = cal.startOfDay(for: now)
        dates = (0..<371).map { cal.date(byAdding: .day, value: $0 - offset, to: start)! }
        values = dates.map { snapshot.days[TimeLog.key($0)] ?? 0 }
    }

    func duration(_ seconds: Double) -> String {
        let minutes = Int(seconds / 60)
        return "\(minutes / 60)h \(minutes % 60)m"
    }

    func metric(_ name: String, _ count: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(name).foregroundStyle(.secondary)
            Text(duration(values[(today-count+1)...today].reduce(0, +))).font(.title2.bold())
        }.frame(maxWidth: .infinity, alignment: .leading).padding()
            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
    }

    func intensity(_ value: Double) -> Color {
        if value <= 0 { return .white.opacity(0.08) }
        return .green.opacity(value < 1800 ? 0.3 : value < 5400 ? 0.5 : value < 10800 ? 0.75 : 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                metric("Today", 1)
                metric("Last 7 days", 7)
                metric("Past year", 365)
            }
            Text("Productive time").font(.headline)
            HStack(spacing: 3) {
                ForEach(0..<53, id: \.self) { week in
                    VStack(spacing: 3) {
                        ForEach(0..<7, id: \.self) { day in
                            let i = week * 7 + day
                            RoundedRectangle(cornerRadius: 2)
                                .fill(i > today ? Color.clear : intensity(values[i]))
                                .aspectRatio(1, contentMode: .fit)
                                .help(TimeLog.key(dates[i]) + " · " + duration(values[i]))
                        }
                    }
                }
            }
            HStack {
                Text(TimeLog.key(dates[0]))
                Spacer()
                Text("Less")
                ForEach([0, 1, 1800, 5400, 10800], id: \.self) { n in
                    RoundedRectangle(cornerRadius: 2).fill(intensity(Double(n))).frame(width: 12, height: 12)
                }
                Text("More")
            }.font(.caption).foregroundStyle(.secondary)
        }
    }
}
