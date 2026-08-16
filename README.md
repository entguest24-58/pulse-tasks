# Pulse Tasks

A small **task manager** used as a CodeValid + PostHog SDLC demo.

- **Web:** React (Vite) on port `5174`
- **API:** Node.js + TypeScript (Express) on `PORT` (default **6713**)
- **Data:** JSON file store (`data/app.json`)
- **Observability:** [PostHog US Cloud](https://us.posthog.com) — pageviews, identified users, product events, and **session replay**

This is a generic application repo. CodeValid onboarding / functional mapping / test generation run against the GitHub remote. Do not treat generated `.codevalid/` as source of truth to commit back unless you are deliberately capturing ground truth locally.

## Features in this demo

1. **Personal task board** — register / sign in, create tasks, list them, mark complete, delete.
2. **Task comments** — open a task and add comments.

## Local run

```bash
cp .env.example .env
npm install
npm run dev
```

- UI: http://localhost:5174
- API health: http://localhost:6713/api/health

Demo user (seeded on first API start): `alex@pulse.dev` / `Password123!`

Production-style single process (API serves the built UI):

```bash
npm run build
npm start
```

## PostHog

| Setting | Value |
|---------|--------|
| Project token | `phc_wq4wMAHYvFZbE4ZcQhTnLLZSuZciZs5Mj4s3MEVuSWcC` (write-only, used by SDKs) |
| Project ID | `561143` |
| Region | US Cloud (`https://us.i.posthog.com`) |

Frontend (`posthog-js`) records sessions (passwords masked) and identifies the signed-in user. Backend (`posthog-node`) captures `user_signed_up`, `user_logged_in`, `task_created`, `task_updated` / `task_completed`, `task_deleted`, and `comment_added`. Capture is fail-open: a PostHog outage does not fail API requests. Set `POSTHOG_DISABLED=true` to skip server capture (useful in isolated test compose).

## API

| Method | Path | Auth |
|--------|------|------|
| GET | `/api/health` | no |
| POST | `/api/auth/register` | no |
| POST | `/api/auth/login` | no |
| POST | `/api/auth/logout` | cookie |
| GET | `/api/auth/me` | cookie |
| GET | `/api/tasks` | cookie |
| POST | `/api/tasks` | cookie |
| GET | `/api/tasks/:id` | cookie |
| PATCH | `/api/tasks/:id` | cookie |
| DELETE | `/api/tasks/:id` | cookie |
| GET | `/api/tasks/:id/comments` | cookie |
| POST | `/api/tasks/:id/comments` | cookie |

Session cookie: `pulse_token`.

## Seeded credentials

| Email | Password |
|-------|----------|
| alex@pulse.dev | Password123! |
