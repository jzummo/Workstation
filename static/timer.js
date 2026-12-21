let days = {};
let runningSince = null; // epoch seconds
const WEEKS = 53;
const LEVELS = [1, 1800, 5400, 10800]; // thresholds in seconds for l1..l4 (>0, 30m, 1.5h, 3h)

const keyOf = d => d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0");

function hms(sec) {
  sec = Math.max(0, Math.floor(sec));
  const h = Math.floor(sec / 3600), m = Math.floor((sec % 3600) / 60), s = sec % 60;
  return h + ":" + String(m).padStart(2, "0") + ":" + String(s).padStart(2, "0");
}
function hm(sec) {
  const h = Math.floor(sec / 3600), m = Math.floor((sec % 3600) / 60);
  return h > 0 ? h + "h " + m + "m" : m + "m";
}

// finalized days plus the currently running session, split at local midnight
function effectiveDays() {
  const out = Object.assign({}, days);
  if (runningSince) {
    let cur = runningSince * 1000;
    const end = Date.now();
    while (cur < end) {
      const d = new Date(cur);
      const mid = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1).getTime();
      const segEnd = Math.min(end, mid);
      const k = keyOf(d);
      out[k] = (out[k] || 0) + (segEnd - cur) / 1000;
      cur = segEnd;
    }
  }
  return out;
}

function levelOf(sec) {
  if (sec <= 0) return 0;
  let l = 0;
  LEVELS.forEach((t, i) => { if (sec >= t) l = i + 1; });
  return l;
}

function renderHeat(eff) {
  const now = new Date();
  const todayMid = new Date(now.getFullYear(), now.getMonth(), now.getDate());
  const start = new Date(todayMid);
  start.setDate(start.getDate() - todayMid.getDay() - (WEEKS - 1) * 7); // Sunday, WEEKS-1 weeks back
  let cells = "", months = "", lastMonth = -1, total = 0;
  for (let w = 0; w < WEEKS; w++) {
    const weekStart = new Date(start); weekStart.setDate(start.getDate() + w * 7);
    const mo = weekStart.getMonth();
    months += "<div>" + (mo !== lastMonth ? weekStart.toLocaleString(undefined, { month: "short" }) : "") + "</div>";
    lastMonth = mo;
    for (let d = 0; d < 7; d++) {
      const day = new Date(start); day.setDate(start.getDate() + w * 7 + d);
      if (day > todayMid) { cells += '<div class="cell future"></div>'; continue; }
      const sec = eff[keyOf(day)] || 0;
      total += sec;
      const label = day.toLocaleDateString(undefined, { weekday: "short", month: "short", day: "numeric", year: "numeric" });
      cells += `<div class="cell l${levelOf(sec)}" title="${label}: ${sec > 0 ? hm(sec) : "no time logged"}"></div>`;
    }
  }
  document.getElementById("heat").innerHTML = cells;
  document.getElementById("months").innerHTML = months;
  document.getElementById("sTotal").textContent = hm(total);
  let week = 0;
  for (let i = 0; i < 7; i++) { const d = new Date(todayMid); d.setDate(d.getDate() - i); week += eff[keyOf(d)] || 0; }
  document.getElementById("sWeek").textContent = hm(week);
  document.getElementById("sToday").textContent = hm(eff[keyOf(todayMid)] || 0);
}

let lastHeatKey = "";
function render(force) {
  const eff = effectiveDays();
  const clock = document.getElementById("clock");
  const btn = document.getElementById("toggle");
  if (runningSince) {
    clock.textContent = hms(Date.now() / 1000 - runningSince);
    clock.classList.add("on");
    document.getElementById("sub").textContent = "Logging productive time...";
    btn.textContent = "Stop"; btn.className = "big stop";
    document.title = hms(Date.now() / 1000 - runningSince) + " - Timer";
  } else {
    clock.textContent = "0:00:00";
    clock.classList.remove("on");
    document.getElementById("sub").textContent = "Not running";
    btn.textContent = "Start"; btn.className = "big start";
    document.title = "Timer";
  }
  // redraw the grid only when the minute-level data changes
  const k = JSON.stringify(Object.values(eff).map(v => Math.floor(v / 60))) + Object.keys(eff).length;
  if (force || k !== lastHeatKey) { lastHeatKey = k; renderHeat(eff); }
}

async function refresh() {
  const data = await (await request("/api/timer")).json();
  days = data.days; runningSince = data.running_since;
  render(true);
  const wrap = document.getElementById("heatWrap");
  wrap.scrollLeft = wrap.scrollWidth;
}

async function toggle() {
  const action = runningSince ? "stop" : "start";
  const data = await (await request("/api/timer/" + action, { method: "POST" })).json();
  days = data.days; runningSince = data.running_since;
  render(true);
}

setInterval(() => render(false), 1000);
window.addEventListener("focus", refresh);
refresh();
