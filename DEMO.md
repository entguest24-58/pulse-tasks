# Pulse Tasks — live demo scenarios (CodeValid MCP)

Workspace owner: `2b8afa89-ff26-4f6b-a4c0-a9e6a6ccecf0`  
GitHub: `entguest24-58/pulse-tasks`  
PostHog project: `561143` (US Cloud)

Use these two scripts in a Cursor chat that has **CodeValid MCP** connected (`list_workspaces` / `select_workspace` first if more than one workspace is visible). Prefer the Pulse Tasks workspace by name.

---

## Scenario 1 — Add a new feature with MCP (specify → clarify → create_document)

**Story to tell:** A PM (or engineer) describes a new capability in chat. CodeValid already knows the onboarded features, so the model can write a spec that does not contradict the task board or comments, then persist it as a requirements document. Feature Analysis turns that document into a new feature. Then you run FM → TG → CS on the new task id.

**Prompt to paste:**

> Select the Pulse Tasks workspace. I want to add a new product feature: **due dates on personal tasks**. A signed-in person should be able to set an optional due date when creating or editing a task. The task list should show the due date. Tasks whose due date is before today and that are not done should be visually marked overdue. A due date is a calendar date only (no time). Clearing the due date is allowed. Do not change comments. Use CodeValid specify, then clarify. After the spec looks right, create the document in CodeValid so Feature Analysis can pick it up.

**What the model should do (MCP):**

1. `select_workspace` (or resolve by name) for Pulse Tasks.
2. `specify` with the due-date description — returns related features (task board, comments) and a spec skeleton.
3. Write a WHAT/WHY spec (no stack, no API paths).
4. `clarify` with `draft_spec` (and `mode=feature`). Ask at most a few questions if needed (e.g. timezone: use the person's local calendar date).
5. Ask you before persisting, then `create_document` with the markdown spec (`filename` like `due-dates.md`).
6. Wait ~30s (or trigger **Generate specification breakdown** in EditorApp) and `list_features` until the due-date feature appears.

**Then in CodeValid (after the feature is on the list):**

- Run Functional Mapping for that new `task_id` only.
- Run Test Generation for one seed.
- Run Code Suggestion on that case — it should fail on application code until someone implements due dates (today the API ignores `dueDate` if sent). That is the intended “new feature gap” story.

**Optional attach:** Only if you say yes to “tag this in CodeValid”, the model may `attach_to_feature`. Skip for the happy-path demo.

---

## Scenario 2 — Create a new issue with MCP, then BugFix

**Story to tell:** Someone reports a real product bug in chat. MCP issue-mode clarify pins **actual vs intended** against existing features, then `upsert_issue` creates a **manual issue** (not a test-run failure). That row is what **BugFixTemporalWorker** consumes.

**Planted bug in this repo (working features still pass short-title tests):**

- **Actual:** Creating a task silently keeps only the first 80 characters of the title.
- **Intended (feature 1):** A title may be up to **200** characters; longer titles are **rejected**, not truncated.

**Prompt to paste:**

> Select the Pulse Tasks workspace. I am reporting a bug, not a new feature. Actual: when I create a task whose title is 120 characters, the saved title is only 80 characters and I get no error. Intended: titles up to 200 characters must be stored in full; titles longer than 200 must be rejected. Use CodeValid clarify in issue mode, then create the issue.

**What the model should do (MCP):**

1. `clarify` with `mode=issue` and `draft_spec` set to the symptom (or `task_id` of Personal task board if already listed).
2. Ask suggested questions one at a time until actual vs intended is sharp (you can answer from the planted bug above).
3. `upsert_issue` with a clear **title** and **description** only (no Temporal notify from MCP).
4. Ask whether to tag the conversation; `attach_to_issue` **only after an explicit yes**.

**Then trigger BugFixTemporalWorker** (after you have the issue id from `list_issues` / the upsert response):

```bash
# In BugFixTemporalWorker, point PAYLOAD at Pulse Tasks and the new issue_id, then:
.venv/bin/python -m src.test_trigger
```

`BugFixIssueInput` fields: `issue_id`, `workspace_id`, `repo_id` (workspace id as string), `git_repo_url`, `default_branch=main`, `installation_id=151847574`, `repo_full_name=entguest24-58/pulse-tasks`, `issue_title`, `issue_description`.

The worker clones, branches, runs OpenCode against the issue text, and opens a PR. MCP never starts that worker — you do (or EditorApp will, once notify is wired).

---

## PostHog check during the demo

1. Sign in as `alex@pulse.dev` / `Password123!` (or register a new email).
2. Create a task, complete it, add a comment.
3. In PostHog project **561143**: Live events (`task_created`, `task_completed`, `comment_added`) and **Session replay** for that browser session.
