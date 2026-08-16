import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import type { Comment, Database, Task, User } from "./types.js";

const __dirname = path.dirname(fileURLToPath(import.meta.url));

function dataFile(): string {
  const fromEnv = process.env.DATA_FILE;
  if (fromEnv) return path.resolve(fromEnv);
  return path.resolve(__dirname, "../../../data/app.json");
}

function emptyDb(): Database {
  return { users: [], tasks: [], comments: [] };
}

function load(): Database {
  const file = dataFile();
  fs.mkdirSync(path.dirname(file), { recursive: true });
  if (!fs.existsSync(file)) {
    const db = emptyDb();
    fs.writeFileSync(file, JSON.stringify(db, null, 2));
    return db;
  }
  try {
    const parsed = JSON.parse(fs.readFileSync(file, "utf8")) as Database;
    return {
      users: parsed.users ?? [],
      tasks: parsed.tasks ?? [],
      comments: parsed.comments ?? [],
    };
  } catch {
    return emptyDb();
  }
}

function save(db: Database): void {
  const file = dataFile();
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, JSON.stringify(db, null, 2));
}

export function withDb<T>(fn: (db: Database) => T): T {
  const db = load();
  const result = fn(db);
  save(db);
  return result;
}

export function readDb(): Database {
  return load();
}

export function findUserByEmail(email: string): User | undefined {
  return load().users.find((u) => u.email.toLowerCase() === email.toLowerCase());
}

export function findUserById(id: string): User | undefined {
  return load().users.find((u) => u.id === id);
}

export function publicUser(user: User): { id: string; email: string; name: string } {
  return { id: user.id, email: user.email, name: user.name };
}

export function tasksForUser(userId: string): Task[] {
  return load()
    .tasks.filter((t) => t.userId === userId)
    .sort((a, b) => b.createdAt.localeCompare(a.createdAt));
}

export function commentsForTask(taskId: string): Comment[] {
  return load()
    .comments.filter((c) => c.taskId === taskId)
    .sort((a, b) => a.createdAt.localeCompare(b.createdAt));
}
