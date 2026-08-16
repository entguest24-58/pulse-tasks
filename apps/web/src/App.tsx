import { useEffect, useMemo, useState } from "react";
import { api, type Comment, type Task, type TaskStatus, type User } from "./api";
import { capture, identifyUser, resetUser } from "./posthog";

type Mode = "login" | "register";

function statusLabel(status: TaskStatus): string {
  if (status === "in_progress") return "In progress";
  if (status === "done") return "Done";
  return "To do";
}

export default function App() {
  const [user, setUser] = useState<User | null>(null);
  const [ready, setReady] = useState(false);
  const [mode, setMode] = useState<Mode>("login");
  const [error, setError] = useState("");
  const [tasks, setTasks] = useState<Task[]>([]);
  const [selectedId, setSelectedId] = useState<string | null>(null);
  const [comments, setComments] = useState<Comment[]>([]);

  async function refreshTasks(): Promise<Task[]> {
    const { tasks: next } = await api.listTasks();
    setTasks(next);
    return next;
  }

  useEffect(() => {
    api
      .me()
      .then(({ user: me }) => {
        setUser(me);
        identifyUser(me.id, { email: me.email, name: me.name });
        return refreshTasks();
      })
      .catch(() => setUser(null))
      .finally(() => setReady(true));
  }, []);

  useEffect(() => {
    if (!selectedId) {
      setComments([]);
      return;
    }
    api
      .getTask(selectedId)
      .then(({ comments: next }) => setComments(next))
      .catch(() => setComments([]));
  }, [selectedId]);

  const selected = useMemo(
    () => tasks.find((t) => t.id === selectedId) || null,
    [tasks, selectedId],
  );

  async function onAuth(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    setError("");
    const form = new FormData(e.currentTarget);
    try {
      const payload = {
        email: String(form.get("email") || ""),
        password: String(form.get("password") || ""),
        name: String(form.get("name") || ""),
      };
      const { user: me } =
        mode === "register" ? await api.register(payload) : await api.login(payload);
      setUser(me);
      identifyUser(me.id, { email: me.email, name: me.name });
      capture(mode === "register" ? "web_signed_up" : "web_logged_in");
      await refreshTasks();
    } catch (err) {
      setError(err instanceof Error ? err.message : "Something went wrong");
    }
  }

  async function onCreate(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    setError("");
    const form = e.currentTarget;
    const data = new FormData(form);
    try {
      const { task } = await api.createTask({
        title: String(data.get("title") || ""),
        description: String(data.get("description") || ""),
      });
      capture("web_task_created", { task_id: task.id });
      form.reset();
      const next = await refreshTasks();
      setSelectedId(task.id);
      if (!next.find((t) => t.id === task.id)) setTasks((prev) => [task, ...prev]);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Could not create task");
    }
  }

  async function setStatus(task: Task, status: TaskStatus) {
    const { task: updated } = await api.updateTask(task.id, { status });
    capture(status === "done" ? "web_task_completed" : "web_task_updated", { task_id: task.id, status });
    setTasks((prev) => prev.map((t) => (t.id === updated.id ? updated : t)));
  }

  async function onDelete(task: Task) {
    await api.deleteTask(task.id);
    capture("web_task_deleted", { task_id: task.id });
    setTasks((prev) => prev.filter((t) => t.id !== task.id));
    if (selectedId === task.id) setSelectedId(null);
  }

  async function onComment(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    if (!selected) return;
    const form = e.currentTarget;
    const body = String(new FormData(form).get("body") || "");
    const { comment } = await api.addComment(selected.id, body);
    capture("web_comment_added", { task_id: selected.id });
    setComments((prev) => [...prev, comment]);
    form.reset();
  }

  if (!ready) {
    return (
      <div className="shell">
        <p className="lede">Loading Pulse…</p>
      </div>
    );
  }

  if (!user) {
    return (
      <div className="shell">
        <div className="card auth-card">
          <h1 className="brand" data-testid="app-title">
            Pulse <span>Tasks</span>
          </h1>
          <p className="lede">A small board for work you actually intend to finish.</p>
          <div className="tabs">
            <button
              className="btn secondary"
              aria-selected={mode === "login"}
              data-testid="tab-login"
              onClick={() => setMode("login")}
              type="button"
            >
              Sign in
            </button>
            <button
              className="btn secondary"
              aria-selected={mode === "register"}
              data-testid="tab-register"
              onClick={() => setMode("register")}
              type="button"
            >
              Create account
            </button>
          </div>
          <form onSubmit={onAuth}>
            {mode === "register" && (
              <>
                <label htmlFor="name">Name</label>
                <input id="name" name="name" data-testid="name-input" required />
              </>
            )}
            <label htmlFor="email">Email</label>
            <input id="email" name="email" type="email" data-testid="email-input" required />
            <label htmlFor="password">Password</label>
            <input
              id="password"
              name="password"
              type="password"
              data-testid="password-input"
              minLength={8}
              required
            />
            {error && <p className="error">{error}</p>}
            <div className="row" style={{ marginTop: 16 }}>
              <button className="btn" data-testid={mode === "register" ? "register-submit" : "login-submit"}>
                {mode === "register" ? "Create account" : "Sign in"}
              </button>
            </div>
          </form>
          <p className="meta">Demo account: alex@pulse.dev / Password123!</p>
        </div>
      </div>
    );
  }

  return (
    <div className="shell">
      <header className="topbar">
        <h1 className="brand" data-testid="app-title">
          Pulse <span>Tasks</span>
        </h1>
        <div className="user-chip">
          <span data-testid="current-user">{user.name}</span>
          <button
            className="btn secondary small"
            data-testid="logout-button"
            type="button"
            onClick={async () => {
              await api.logout();
              resetUser();
              setUser(null);
              setTasks([]);
              setSelectedId(null);
            }}
          >
            Log out
          </button>
        </div>
      </header>

      {error && <p className="error">{error}</p>}

      <div className="detail-grid">
        <section>
          <form className="card composer" onSubmit={onCreate}>
            <h2>New task</h2>
            <label htmlFor="title">Title</label>
            <input id="title" name="title" data-testid="task-title-input" required />
            <label htmlFor="description">Notes</label>
            <textarea id="description" name="description" data-testid="task-description-input" />
            <div className="row" style={{ marginTop: 14 }}>
              <button className="btn" data-testid="create-task-submit">
                Add task
              </button>
            </div>
          </form>

          <div className="task-list" data-testid="task-list">
            {tasks.length === 0 && <p className="empty">No tasks yet. Add one above.</p>}
            {tasks.map((task) => (
              <article
                key={task.id}
                className="card task-row"
                data-testid={`task-row-${task.id}`}
              >
                <div>
                  <button
                    className="btn ghost"
                    type="button"
                    onClick={() => setSelectedId(task.id)}
                    data-testid={`task-open-${task.id}`}
                    style={{ padding: 0, fontWeight: 700, color: "inherit" }}
                  >
                    <h3>{task.title}</h3>
                  </button>
                  {task.description && <p>{task.description}</p>}
                  <div className="meta">
                    <span className={`badge ${task.status}`}>{statusLabel(task.status)}</span>
                    {new Date(task.createdAt).toLocaleString()}
                  </div>
                </div>
                <div className="row">
                  {task.status !== "done" && (
                    <button
                      className="btn teal small"
                      type="button"
                      data-testid={`task-complete-${task.id}`}
                      onClick={() => setStatus(task, "done")}
                    >
                      Complete
                    </button>
                  )}
                  {task.status === "todo" && (
                    <button
                      className="btn secondary small"
                      type="button"
                      onClick={() => setStatus(task, "in_progress")}
                    >
                      Start
                    </button>
                  )}
                  <button
                    className="btn danger small"
                    type="button"
                    data-testid={`task-delete-${task.id}`}
                    onClick={() => onDelete(task)}
                  >
                    Delete
                  </button>
                </div>
              </article>
            ))}
          </div>
        </section>

        <aside className="card" data-testid="task-detail">
          {!selected && <p className="empty">Select a task to add comments.</p>}
          {selected && (
            <>
              <h2>{selected.title}</h2>
              <p className="lede">{selected.description || "No notes."}</p>
              <form onSubmit={onComment}>
                <label htmlFor="body">Comment</label>
                <textarea id="body" name="body" data-testid="comment-body-input" required />
                <div className="row" style={{ marginTop: 12 }}>
                  <button className="btn small" data-testid="add-comment-submit">
                    Add comment
                  </button>
                </div>
              </form>
              <div data-testid="comment-list">
                {comments.length === 0 && <p className="empty">No comments yet.</p>}
                {comments.map((comment) => (
                  <div className="comment" key={comment.id} data-testid={`comment-${comment.id}`}>
                    <div>{comment.body}</div>
                    <time>{new Date(comment.createdAt).toLocaleString()}</time>
                  </div>
                ))}
              </div>
            </>
          )}
        </aside>
      </div>
    </div>
  );
}
