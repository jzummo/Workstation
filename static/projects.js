let projects = [];
const grid = document.getElementById("grid");
const modal = document.getElementById("modal");

async function load() {
  const res = await request("/api/projects");
  projects = await res.json();
  render();
}

function render() {
  grid.innerHTML = projects.map((p, i) => `
    <div class="card">
      <div class="card-top">
        <div class="title">${escapeHtml(p.name)}</div>
        <button type="button" class="badge ${p.status}"
          title="Change to ${statusLabel(nextStatus(p.status))}"
          aria-label="${escapeHtml(p.name)}: ${statusLabel(p.status)}. Change to ${statusLabel(nextStatus(p.status))}"
          onclick="cycleStatus(${i}, this)">${statusLabel(p.status)}</button>
      </div>
      <div class="next">${escapeHtml(p.next_step || "No next step set")}</div>
      <div class="path">${escapeHtml(p.path)}</div>
      <div class="actions">
        <button onclick="openTarget('finder', ${i})">Finder</button>
        <button onclick="openTarget('vscode', ${i})">VS Code</button>
        <button onclick="openTarget('terminal', ${i})">Terminal</button>
        <button onclick="openTarget('claude', ${i})">Open in Claude</button>
        ${p.webpage ? `<button onclick="openTarget('webpage', ${i})">Open in Webpage</button>` : ""}
        ${p.obsidian_uri ? `<button onclick="openTarget('obsidian', ${i})">Obsidian</button>` : ""}
      </div>
      <div class="manage-row">
        <button class="edit" onclick="openModal(${i})">Edit</button>
        <button class="danger" onclick="del(${i})">✕</button>
      </div>
    </div>
  `).join("");
}

function statusLabel(status) {
  return status === "Done" ? "Complete" : status;
}

function nextStatus(status) {
  return {Active: "Paused", Paused: "Done", Done: "Active"}[status] || "Active";
}

async function cycleStatus(i, button) {
  button.disabled = true;
  const project = projects[i];
  const previous = project.status;
  project.status = nextStatus(previous);
  try {
    await save();
    grid.querySelectorAll(".badge")[i]?.focus({preventScroll: true});
  } catch (error) {
    project.status = previous;
    button.disabled = false;
    button.focus();
    alert("Could not save the status. Check the dashboard server and try again.");
  }
}

async function openTarget(app, i) {
  await request("/api/open", {method: "POST", body: JSON.stringify({app, index: i})});
}

function openModal(i = -1) {
  document.getElementById("editIndex").value = i;
  const p = i >= 0 ? projects[i] : { name: "", status: "Active", next_step: "", path: "", obsidian_uri: "" };
  for (const k of ["name", "status", "next_step", "path", "obsidian_uri", "webpage"]) {
    document.getElementById(k).value = p[k] || "";
  }
  webpage.setCustomValidity("");
  modal.showModal();
}

const webpage = document.getElementById("webpage");
webpage.addEventListener("input", () => webpage.setCustomValidity(""));

document.getElementById("form").addEventListener("submit", async (event) => {
  event.preventDefault();
  const link = webpage.value.trim();
  if (link) {
    try {
      const url = new URL(link);
      if (!/^https?:\/\//i.test(link) || /[\s\\]/.test(link) || url.username || url.password || url.port === "0") {
        throw new Error();
      }
    } catch {
      webpage.setCustomValidity("Enter an http:// or https:// URL without credentials.");
      webpage.reportValidity();
      return;
    }
  }
  const i = parseInt(document.getElementById("editIndex").value, 10);
  const val = id => document.getElementById(id).value;
  const item = {
    name: val("name"), status: val("status"), next_step: val("next_step"),
    path: val("path"), obsidian_uri: val("obsidian_uri"), webpage: link
  };
  const updated = projects.slice();
  if (i >= 0) updated[i] = item; else updated.unshift(item);
  await save(updated);
  modal.close();
});

async function del(i) {
  if (!confirm(`Remove "${projects[i].name}" from dashboard?`)) return;
  projects.splice(i, 1);
  await save();
}

async function save(updated = projects) {
  await request("/api/projects", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(updated)
  });
  projects = updated;
  render();
}

function escapeHtml(s) {
  return String(s).replace(/[&<>"']/g, c => ({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
}

load();
