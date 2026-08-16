import { authSession, emptyEvents } from "./mock-data.js";

function json(route, status, body) {
  return route.fulfill({
    status,
    contentType: "application/json",
    body: JSON.stringify(body),
  });
}

export async function setupMockRoutes(page, options = {}) {
  const tasks = options.tasks ?? [];
  const taskDetail = options.taskDetail ?? null;
  const comments = options.comments ?? emptyEvents;
  const session = options.session ?? authSession;

  await page.route("**/api/auth/me", async (route) => json(route, 200, session));
  await page.route("**/api/auth/login", async (route) => json(route, 200, session));
  await page.route("**/api/auth/register", async (route) => json(route, 201, session));
  await page.route("**/api/auth/logout", async (route) => json(route, 200, { ok: true }));
  await page.route("**/api/tasks", async (route) => {
    const method = route.request().method();
    if (method === "GET") {
      return json(route, 200, { tasks });
    }
    return route.fallback();
  });
  await page.route("**/api/tasks/*", async (route) => {
    const method = route.request().method();
    if (method === "GET") {
      if (!taskDetail) return json(route, 404, { error: "Task not found" });
      return json(route, 200, { task: taskDetail, comments });
    }
    return route.fallback();
  });
}

export { json };
