import { run } from "uebersicht";

const API = "http://127.0.0.1:8765";
export const command = `curl -fsS --max-time 2 ${API}/api/state`;

// Refresh every second so the timer clock ticks and browser edits show up quickly
export const refreshFrequency = 1000;

export const className = `
  top: 40px;
  right: 40px;
  width: 340px;
  max-height: 75vh;
  overflow-y: auto;
  font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
  color: #e6e8ed;
  z-index: 1;
`;

const styles = {
  panel: {
    background: "rgba(18, 21, 28, 0.82)",
    backdropFilter: "blur(18px)",
    WebkitBackdropFilter: "blur(18px)",
    border: "1px solid rgba(255, 255, 255, 0.12)",
    borderRadius: "14px",
    padding: "16px",
    boxShadow: "0 12px 32px rgba(0, 0, 0, 0.35)",
  },
  header: {
    display: "flex",
    justifyContent: "space-between",
    alignItems: "center",
    marginBottom: "12px",
  },
  title: {
    fontSize: "14px",
    fontWeight: 600,
    letterSpacing: "0.02em",
    color: "#ffffff",
  },
  webBtn: {
    background: "rgba(79, 140, 255, 0.22)",
    color: "#8ab4ff",
    border: "1px solid rgba(79, 140, 255, 0.35)",
    borderRadius: "6px",
    padding: "3px 8px",
    fontSize: "11px",
    cursor: "pointer",
  },
  card: {
    background: "rgba(255, 255, 255, 0.05)",
    border: "1px solid rgba(255, 255, 255, 0.08)",
    borderRadius: "10px",
    padding: "11px 12px",
    marginBottom: "9px",
  },
  cardTop: {
    display: "flex",
    justifyContent: "space-between",
    alignItems: "center",
    gap: "8px",
    marginBottom: "4px",
  },
  projectName: {
    fontSize: "13px",
    fontWeight: 600,
    color: "#f1f3f7",
  },
  nextStep: {
    fontSize: "11px",
    color: "#9aa3b5",
    lineHeight: 1.35,
    marginBottom: "8px",
  },
  actions: {
    display: "flex",
    flexWrap: "wrap",
    gap: "5px",
  },
  btn: {
    background: "rgba(255, 255, 255, 0.09)",
    color: "#e6e8ed",
    border: "1px solid rgba(255, 255, 255, 0.12)",
    borderRadius: "5px",
    padding: "4px 8px",
    fontSize: "11px",
    cursor: "pointer",
  },
  section: {
    fontSize: "11px",
    fontWeight: 600,
    letterSpacing: "0.06em",
    textTransform: "uppercase",
    color: "#8b93a7",
    margin: "14px 0 8px",
  },
  clock: {
    fontSize: "30px",
    fontWeight: 600,
    fontVariantNumeric: "tabular-nums",
    color: "#f1f3f7",
  },
  timerRow: {
    display: "flex",
    justifyContent: "space-between",
    alignItems: "center",
  },
  todoRow: {
    display: "flex",
    alignItems: "center",
    gap: "8px",
    padding: "6px 2px",
    fontSize: "12px",
    color: "#e6e8ed",
    cursor: "pointer",
    borderBottom: "1px solid rgba(255, 255, 255, 0.06)",
  },
  box: {
    width: "13px",
    height: "13px",
    flex: "none",
    borderRadius: "3px",
    border: "1.5px solid #8b93a7",
  },
  empty: {
    fontSize: "12px",
    color: "#8b93a7",
    textAlign: "center",
    padding: "12px 0",
  },
};

const badgeStyle = (status) => {
  const colors = {
    Active: { bg: "rgba(34, 197, 94, 0.18)", fg: "#4ade80" },
    Paused: { bg: "rgba(234, 179, 8, 0.18)", fg: "#facc15" },
    Done: { bg: "rgba(100, 116, 139, 0.25)", fg: "#94a3b8" },
  };
  const c = colors[status] || colors.Active;
  return {
    cursor: "pointer",
    border: "none",
    flexShrink: 0,
    background: c.bg,
    color: c.fg,
    fontSize: "10px",
    fontWeight: 600,
    padding: "5px 8px",
    borderRadius: "99px",
    textTransform: "uppercase",
  };
};

// Safely single-quote paths for shell commands
const shQuote = (s) => `'${String(s).replace(/'/g, `'\\''`)}'`;

const openFinder = (p) => run(`open ${shQuote(p)}`);
const openVSCode = (p) => run(`open -a "Visual Studio Code" ${shQuote(p)}`);
const openTerminal = (p) => run(`open -a "Terminal" ${shQuote(p)}`);
const openObsidian = (uri) => run(`open ${shQuote(uri)}`);
const post = (path, body) =>
  run(`curl -fsS -H 'X-Workstation: 1' -X POST ${body !== undefined ? `-H 'Content-Type: application/json' -d ${shQuote(JSON.stringify(body))} ` : ""}${API}${path}`);
const nextStatus = { Active: "Paused", Paused: "Done", Done: "Active" };
const statusLabel = (status) => status === "Done" ? "Complete" : status;

const cycleStatus = async (project, index) => {
  // Read current data so a widget refresh delay doesn't undo browser edits.
  const current = JSON.parse(await run(`curl -fsS --max-time 3 ${API}/api/projects`));
  const target = current[index];
  if (!target || target.name !== project.name || target.path !== project.path) return;
  target.status = nextStatus[target.status] || "Active";
  await post("/api/projects", current);
};

const startTimer = () => post("/api/timer/start");
const stopTimer = () => post("/api/timer/stop");
const completeTodo = (todos, i) =>
  post("/api/todos", todos.map((t, j) => (j === i ? { ...t, done: true } : t)));

const keyOf = (d) =>
  `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`;
const hms = (sec) => {
  sec = Math.max(0, Math.floor(sec));
  const h = Math.floor(sec / 3600), m = Math.floor((sec % 3600) / 60), s = sec % 60;
  return `${h}:${String(m).padStart(2, "0")}:${String(s).padStart(2, "0")}`;
};
const hm = (sec) => {
  const h = Math.floor(sec / 3600), m = Math.floor((sec % 3600) / 60);
  return h > 0 ? `${h}h ${m}m` : `${m}m`;
};
// Seconds logged today: finished sessions plus the running one (clipped at midnight)
const secondsToday = (log) => {
  const now = new Date();
  const midnight = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
  let total = (log.days && log.days[keyOf(now)]) || 0;
  if (log.running_since) total += (Date.now() - Math.max(log.running_since * 1000, midnight)) / 1000;
  return total;
};

const openWebDashboard = () => run(`open "${API}"`);

export const render = ({ output, error }) => {
  if (error) {
    return (
      <div style={styles.panel}>
        <div style={styles.empty}>Workstation unavailable: {String(error)}</div>
      </div>
    );
  }

  let projects = [], todos = [], log = { days: {}, running_since: null };
  try {
    ({projects, todos, timer: log} = JSON.parse(output));
  } catch {
    return (
      <div style={styles.panel}>
        <div style={styles.empty}>Start the Workstation server</div>
      </div>
    );
  }

  return (
    <div style={styles.panel}>
      <div style={styles.header}>
        <span style={styles.title}>Projects</span>
        <button style={styles.webBtn} onClick={openWebDashboard}>
          Open Full App
        </button>
      </div>

      {projects.length === 0 ? (
        <div style={styles.empty}>No projects yet.</div>
      ) : (
        projects.map((p, i) => (
          <div key={`${p.name}-${i}`} style={styles.card}>
            <div style={styles.cardTop}>
              <span style={styles.projectName}>{p.name}</span>
              <button
                type="button"
                style={badgeStyle(p.status)}
                title={`Change to ${statusLabel(nextStatus[p.status])}`}
                aria-label={`${p.name}: ${statusLabel(p.status)}. Change to ${statusLabel(nextStatus[p.status])}`}
                onClick={() => cycleStatus(p, i)}
              >
                {statusLabel(p.status)}
              </button>
            </div>
            {p.next_step && <div style={styles.nextStep}>{p.next_step}</div>}
            <div style={styles.actions}>
              <button style={styles.btn} onClick={() => openFinder(p.path)}>
                Finder
              </button>
              <button style={styles.btn} onClick={() => openVSCode(p.path)}>
                VS Code
              </button>
              <button style={styles.btn} onClick={() => openTerminal(p.path)}>
                Terminal
              </button>
              {p.obsidian_uri && (
                <button style={styles.btn} onClick={() => openObsidian(p.obsidian_uri)}>
                  Obsidian
                </button>
              )}
            </div>
          </div>
        ))
      )}

      <div style={styles.section}>Timer</div>
      <div style={styles.card}>
        <div style={styles.timerRow}>
          <div>
            <div style={{ ...styles.clock, color: log.running_since ? "#4ade80" : "#f1f3f7" }}>
              {log.running_since ? hms(Date.now() / 1000 - log.running_since) : "0:00:00"}
            </div>
            <div style={styles.nextStep}>Today: {hm(secondsToday(log))}</div>
          </div>
          <button
            style={{
              ...styles.btn,
              padding: "8px 16px",
              fontSize: "12px",
              fontWeight: 600,
              color: "#fff",
              background: log.running_since ? "#dc2626" : "#16a34a",
              border: "none",
            }}
            onClick={log.running_since ? stopTimer : startTimer}
          >
            {log.running_since ? "Stop" : "Start"}
          </button>
        </div>
      </div>

      <div style={styles.section}>To-Do</div>
      {(() => {
        const open = todos.map((t, i) => ({ t, i })).filter(({ t }) => !t.done);
        if (open.length === 0) return <div style={styles.empty}>All done!</div>;
        return (
          <div>
            {open.slice(0, 8).map(({ t, i }) => (
              <div key={i} style={styles.todoRow} onClick={() => completeTodo(todos, i)}>
                <span style={styles.box} />
                <span>{t.text}</span>
              </div>
            ))}
            {open.length > 8 && <div style={styles.nextStep}>+{open.length - 8} more</div>}
          </div>
        );
      })()}
    </div>
  );
};