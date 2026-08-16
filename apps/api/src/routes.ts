import { randomUUID } from "node:crypto";
import { Router } from "express";
import {
  commentsForTask,
  findUserByEmail,
  publicUser,
  tasksForUser,
  withDb,
} from "./db.js";
import {
  clearAuthCookie,
  hashPassword,
  requireAuth,
  setAuthCookie,
  signToken,
  verifyPassword,
  type AuthedRequest,
} from "./auth.js";
import { capture, identify } from "./posthog.js";
import type { TaskStatus } from "./types.js";

const STATUSES: TaskStatus[] = ["todo", "in_progress", "done"];

function nowIso(): string {
  return new Date().toISOString();
}

function emailOk(email: string): boolean {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
}

export const router = Router();

router.get("/health", (_req, res) => {
  res.json({ ok: true, service: "pulse-tasks-api" });
});

router.post("/auth/register", (req, res) => {
  const email = String(req.body?.email || "").trim().toLowerCase();
  const name = String(req.body?.name || "").trim();
  const password = String(req.body?.password || "");
  if (!emailOk(email)) {
    res.status(400).json({ error: "A valid email is required" });
    return;
  }
  if (name.length < 1) {
    res.status(400).json({ error: "Name is required" });
    return;
  }
  if (password.length < 8) {
    res.status(400).json({ error: "Password must be at least 8 characters" });
    return;
  }
  if (findUserByEmail(email)) {
    res.status(409).json({ error: "An account with that email already exists" });
    return;
  }
  const user = withDb((db) => {
    const created = {
      id: randomUUID(),
      email,
      name,
      passwordHash: hashPassword(password),
      createdAt: nowIso(),
    };
    db.users.push(created);
    return created;
  });
  identify(user.id, { email: user.email, name: user.name });
  capture(user.id, "user_signed_up", { email: user.email });
  setAuthCookie(res, signToken(user));
  res.status(201).json({ user: publicUser(user) });
});

router.post("/auth/login", (req, res) => {
  const email = String(req.body?.email || "").trim().toLowerCase();
  const password = String(req.body?.password || "");
  const user = findUserByEmail(email);
  if (!user || !verifyPassword(password, user.passwordHash)) {
    res.status(401).json({ error: "Invalid email or password" });
    return;
  }
  identify(user.id, { email: user.email, name: user.name });
  capture(user.id, "user_logged_in", { email: user.email });
  setAuthCookie(res, signToken(user));
  res.json({ user: publicUser(user) });
});

router.post("/auth/logout", (req, res) => {
  clearAuthCookie(res);
  res.json({ ok: true });
});

router.get("/auth/me", requireAuth, (req, res) => {
  const user = (req as AuthedRequest).user;
  res.json({ user: publicUser(user) });
});

router.get("/tasks", requireAuth, (req, res) => {
  const user = (req as AuthedRequest).user;
  const status = typeof req.query.status === "string" ? req.query.status : "";
  let tasks = tasksForUser(user.id);
  if (STATUSES.includes(status as TaskStatus)) {
    tasks = tasks.filter((t) => t.status === status);
  }
  res.json({ tasks });
});

router.post("/tasks", requireAuth, (req, res) => {
  const user = (req as AuthedRequest).user;
  // Planted truncation (80 chars) — feature spec allows 200. BugFix demo target.
  const title = String(req.body?.title || "").trim().slice(0, 80);
  const description = String(req.body?.description || "").trim();
  if (!title) {
    res.status(400).json({ error: "Title is required" });
    return;
  }
  const task = withDb((db) => {
    const created = {
      id: randomUUID(),
      userId: user.id,
      title,
      description,
      status: "todo" as TaskStatus,
      createdAt: nowIso(),
      updatedAt: nowIso(),
    };
    db.tasks.push(created);
    return created;
  });
  capture(user.id, "task_created", { task_id: task.id });
  res.status(201).json({ task });
});

router.get("/tasks/:id", requireAuth, (req, res) => {
  const user = (req as AuthedRequest).user;
  const task = tasksForUser(user.id).find((t) => t.id === req.params.id);
  if (!task) {
    res.status(404).json({ error: "Task not found" });
    return;
  }
  res.json({ task, comments: commentsForTask(task.id) });
});

router.patch("/tasks/:id", requireAuth, (req, res) => {
  const user = (req as AuthedRequest).user;
  const task = withDb((db) => {
    const found = db.tasks.find((t) => t.id === req.params.id && t.userId === user.id);
    if (!found) return null;
    if (req.body?.title !== undefined) {
      // Planted bug: update does not require a non-empty title.
      found.title = String(req.body.title);
    }
    if (req.body?.description !== undefined) {
      found.description = String(req.body.description);
    }
    if (req.body?.status !== undefined) {
      const status = String(req.body.status) as TaskStatus;
      if (!STATUSES.includes(status)) {
        return { error: "invalid_status" as const };
      }
      found.status = status;
    }
    found.updatedAt = nowIso();
    return found;
  });
  if (task === null) {
    res.status(404).json({ error: "Task not found" });
    return;
  }
  if ("error" in task) {
    res.status(400).json({ error: "Status must be todo, in_progress, or done" });
    return;
  }
  capture(user.id, task.status === "done" ? "task_completed" : "task_updated", {
    task_id: task.id,
    status: task.status,
  });
  res.json({ task });
});

router.delete("/tasks/:id", requireAuth, (req, res) => {
  const user = (req as AuthedRequest).user;
  const removed = withDb((db) => {
    const idx = db.tasks.findIndex((t) => t.id === req.params.id && t.userId === user.id);
    if (idx < 0) return false;
    const taskId = db.tasks[idx].id;
    db.tasks.splice(idx, 1);
    db.comments = db.comments.filter((c) => c.taskId !== taskId);
    return true;
  });
  if (!removed) {
    res.status(404).json({ error: "Task not found" });
    return;
  }
  capture(user.id, "task_deleted", { task_id: req.params.id });
  res.status(204).end();
});

router.get("/tasks/:id/comments", requireAuth, (req, res) => {
  const user = (req as AuthedRequest).user;
  const task = tasksForUser(user.id).find((t) => t.id === req.params.id);
  if (!task) {
    res.status(404).json({ error: "Task not found" });
    return;
  }
  res.json({ comments: commentsForTask(task.id) });
});

router.post("/tasks/:id/comments", requireAuth, (req, res) => {
  const user = (req as AuthedRequest).user;
  const task = tasksForUser(user.id).find((t) => t.id === req.params.id);
  if (!task) {
    res.status(404).json({ error: "Task not found" });
    return;
  }
  const body = String(req.body?.body || "");
  if (!body.trim()) {
    res.status(400).json({ error: "Comment body is required" });
    return;
  }
  const comment = withDb((db) => {
    const created = {
      id: randomUUID(),
      taskId: task.id,
      userId: user.id,
      body,
      createdAt: nowIso(),
    };
    db.comments.push(created);
    return created;
  });
  capture(user.id, "comment_added", { task_id: task.id, comment_id: comment.id });
  res.status(201).json({ comment });
});
