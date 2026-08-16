# Personal task board

Product requirement for Pulse Tasks.

## Summary

A signed-in person must be able to keep a private list of their own work items. Each person only sees and changes their own tasks. The product is a personal task board, not a shared team workspace.

## User scenarios

1. A new person creates an account with their name, email, and a password of at least 8 characters, and is signed in immediately.
2. A returning person signs in with email and password and sees only their tasks.
3. A signed-in person creates a task with a required title (up to 200 characters) and optional notes.
4. A signed-in person sees their tasks listed, newest first, including title, notes, and status.
5. A signed-in person marks a task as in progress or done. Done tasks remain in the list with a done status.
6. A signed-in person deletes a task they own. After delete, it is gone and cannot be retrieved.
7. A person who is not signed in cannot create, list, update, or delete tasks.
8. A signed-in person can sign out. After sign-out they must sign in again to see tasks.

## Functional requirements

- Account creation requires name, a valid email, and a password at least 8 characters long.
- The same email cannot be registered twice. The product must reject a duplicate email.
- Sign-in with a wrong email or password is rejected. The person is not signed in.
- Every task belongs to exactly one person (the creator). Listing tasks never returns another person's tasks.
- Creating a task without a title is rejected.
- A task title may be up to 200 characters. Titles longer than 200 characters are rejected, not silently shortened.
- Task status is one of: to do, in progress, done. New tasks start as to do.
- Updating a task title to a blank value is rejected.
- Updating a task to an unknown status is rejected.
- Completing a task sets its status to done and that status is visible when the list is loaded again.
- Deleting a task that does not exist or is not owned by the current person is rejected.
- Health of the product can be checked without signing in.

## Success criteria

- After registering, the person is signed in and can create a task without signing in a second time.
- After creating three tasks, the list shows all three, newest first, for that person only.
- After marking a task done and reloading the list, that task still shows as done.
- After deleting a task, it does not appear in the list.
- A second person with a different account never sees the first person's tasks.

## Key entities

- Person: name, email, password.
- Task: title, optional notes, status (to do / in progress / done), owner, created time.

## Assumptions

- There is no password reset in this version.
- There is no sharing or assignment of tasks to other people.
- There are no due dates in this version.

## Edge cases

- Duplicate email on register.
- Empty title on create.
- Title of 200 characters is allowed; 201 is not.
- Requests without a session.
- Delete of an unknown task.
