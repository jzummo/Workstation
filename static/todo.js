/* ---------- To-Do ---------- */
let todos = [];
const todosEl = document.getElementById("todos");

async function loadTodos() {
  todos = await (await request("/api/todos")).json();
  renderTodos();
}

async function saveTodos() {
  await request("/api/todos", {
    method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(todos)
  });
  renderTodos();
}

function renderTodos() {
  todosEl.innerHTML = todos.length ? todos.map((t, i) => `
    <div class="todo ${t.done ? "done" : ""}">
      <input type="checkbox" ${t.done ? "checked" : ""} onchange="toggleTodo(${i})">
      <span>${escapeHtml(t.text)}</span>
      <button class="danger" onclick="delTodo(${i})">✕</button>
    </div>`).join("") : `<div class="empty">Nothing to do. Add a task above.</div>`;
  const left = todos.filter(t => !t.done).length;
  document.getElementById("todoCount").textContent = left + " remaining";
}

document.getElementById("todoForm").addEventListener("submit", e => {
  e.preventDefault();
  const input = document.getElementById("todoInput");
  const text = input.value.trim();
  if (!text) return;
  todos.push({ text, done: false });
  input.value = "";
  saveTodos();
});

function toggleTodo(i) { todos[i].done = !todos[i].done; saveTodos(); }
function delTodo(i) { todos.splice(i, 1); saveTodos(); }
function clearDone() { todos = todos.filter(t => !t.done); saveTodos(); }

function escapeHtml(s) {
  return String(s).replace(/[&<>"']/g, c => ({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
}

loadTodos();
