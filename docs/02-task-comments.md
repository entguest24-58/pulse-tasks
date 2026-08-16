# Task comments

Product requirement for Pulse Tasks.

## Summary

A signed-in person must be able to discuss a task with themselves over time by leaving comments on a task they own. Comments are a history on that task, not a separate inbox.

## User scenarios

1. A signed-in person opens one of their tasks and sees existing comments in the order they were added, oldest first.
2. A signed-in person adds a comment with written text to a task they own. The new comment appears on that task immediately.
3. A signed-in person cannot add a comment to a task they do not own, and cannot see comments on another person's tasks.
4. A comment with no written text (empty or only spaces) is rejected.
5. When a task is deleted, its comments are deleted with it.

## Functional requirements

- Comments exist only on a task. A comment cannot exist without a task.
- Only the owner of a task can list or add comments on that task.
- Adding a comment requires a non-empty body after removing leading and trailing spaces.
- Listing comments returns all comments for that task, oldest first, including the body and the time it was added.
- Adding a comment on a missing task, or a task owned by someone else, is rejected.
- Deleting a task removes every comment that belonged to that task.

## Success criteria

- After adding two comments to a task, both are visible in the order they were written.
- A second person cannot list or add comments on the first person's task.
- After the owner deletes the task, those comments are gone.

## Key entities

- Comment: written body, parent task, author, created time.

## Assumptions

- There is no editing or deleting of individual comments in this version.
- There are no @mentions or notifications.
- Comments are not shared with anyone except the task owner (the same person).

## Edge cases

- Empty or whitespace-only comment body.
- Comment on a task that does not exist.
- Comment on another person's task.
