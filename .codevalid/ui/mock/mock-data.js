export const authUser = {
  id: "user-owner-1",
  username: "alexowner",
  email: "alex@pulse.dev",
  fullName: "Alex Owner",
  phone: "+1 (555) 000-0000",
  organization: "Pulse",
  name: "Alex Owner",
};

export const authSession = {
  user: authUser,
  token: "mock-valid-token",
};

export const emptyEvents = [];

export const ownerTaskWithComments = {
  id: "task-comments-1",
  userId: "user-owner-1",
  title: "Owner task with comments",
  description: "Task for viewing owner comments",
  status: "todo",
  createdAt: "2026-08-16T09:00:00.000Z",
  updatedAt: "2026-08-16T09:00:00.000Z",
};

export const ownerCommentOldest = {
  id: "comment-1",
  taskId: "task-comments-1",
  userId: "user-owner-1",
  body: "First owner comment",
  createdAt: "2026-08-16T10:00:00.000Z",
};

export const ownerCommentNewest = {
  id: "comment-2",
  taskId: "task-comments-1",
  userId: "user-owner-1",
  body: "Second owner comment",
  createdAt: "2026-08-16T11:00:00.000Z",
};

export const commentableOwnerTask = {
  id: "task-comment-create-1",
  userId: "user-owner-1",
  title: "Commentable owner task",
  description: "Task for creating comments",
  status: "todo",
  createdAt: "2026-08-16T12:00:00.000Z",
  updatedAt: "2026-08-16T12:00:00.000Z",
};

export const existingOwnerComment = {
  id: "comment-existing-1",
  taskId: "task-comment-create-1",
  userId: "user-owner-1",
  body: "Existing owner comment",
  createdAt: "2026-08-16T12:01:00.000Z",
};

export const createdValidComment = {
  id: "comment-created-1",
  taskId: "task-comment-create-1",
  userId: "user-owner-1",
  body: "This is a valid comment.",
  createdAt: "2026-08-16T12:05:00.000Z",
};

export const validationTask = {
  id: "task-comment-validation-1",
  userId: "user-owner-1",
  title: "Validation task",
  description: "Task for comment validation",
  status: "todo",
  createdAt: "2026-08-16T12:10:00.000Z",
  updatedAt: "2026-08-16T12:10:00.000Z",
};

export const nonexistentListTask = {
  id: "99999999",
  userId: "user-owner-1",
  title: "Missing task placeholder",
  description: "Placeholder visible in list but missing on lookup",
  status: "todo",
  createdAt: "2026-08-16T12:20:00.000Z",
  updatedAt: "2026-08-16T12:20:00.000Z",
};

export const otherUsersTask = {
  id: "task-other-user-1",
  userId: "user-other-1",
  title: "Another user's private task",
  description: "Should not reveal comments to current user",
  status: "todo",
  createdAt: "2026-08-16T12:30:00.000Z",
  updatedAt: "2026-08-16T12:30:00.000Z",
};

export const deletableTask = {
  id: "task-delete-1",
  userId: "user-owner-1",
  title: "Delete me with comments",
  description: "Task that should cascade delete comments",
  status: "todo",
  createdAt: "2026-08-16T12:40:00.000Z",
  updatedAt: "2026-08-16T12:40:00.000Z",
};

export const deletableTaskComment = {
  id: "comment-delete-1",
  taskId: "task-delete-1",
  userId: "user-owner-1",
  body: "Comment to be deleted with task",
  createdAt: "2026-08-16T12:41:00.000Z",
};

export const immediateCommentTask = {
  id: "task-immediate-comment-1",
  userId: "user-owner-1",
  title: "Immediate update task",
  description: "Task for immediate comment rendering",
  status: "todo",
  createdAt: "2026-08-16T13:00:00.000Z",
  updatedAt: "2026-08-16T13:00:00.000Z",
};

export const existingImmediateComment = {
  id: "comment-immediate-1",
  taskId: "task-immediate-comment-1",
  userId: "user-owner-1",
  body: "Existing comment before submission",
  createdAt: "2026-08-16T13:01:00.000Z",
};

export const createdImmediateComment = {
  id: "comment-immediate-2",
  taskId: "task-immediate-comment-1",
  userId: "user-owner-1",
  body: "New comment",
  createdAt: "2026-08-16T13:05:00.000Z",
};

export const orderedCommentsTask = {
  id: "task-ordered-comments-1",
  userId: "user-owner-1",
  title: "Ordered comments task",
  description: "Task with three ordered comments",
  status: "todo",
  createdAt: "2026-08-16T13:10:00.000Z",
  updatedAt: "2026-08-16T13:10:00.000Z",
};

export const orderedCommentOne = {
  id: "comment-order-1",
  taskId: "task-ordered-comments-1",
  userId: "user-owner-1",
  body: "Oldest comment",
  createdAt: "2026-08-16T13:11:00.000Z",
};

export const orderedCommentTwo = {
  id: "comment-order-2",
  taskId: "task-ordered-comments-1",
  userId: "user-owner-1",
  body: "Middle comment",
  createdAt: "2026-08-16T13:12:00.000Z",
};

export const orderedCommentThree = {
  id: "comment-order-3",
  taskId: "task-ordered-comments-1",
  userId: "user-owner-1",
  body: "Newest existing comment",
  createdAt: "2026-08-16T13:13:00.000Z",
};

export const duplicateCommentsTask = {
  id: "task-duplicate-comments-1",
  userId: "user-owner-1",
  title: "Duplicate comments task",
  description: "Task allowing repeated identical comments",
  status: "todo",
  createdAt: "2026-08-16T14:00:00.000Z",
  updatedAt: "2026-08-16T14:00:00.000Z",
};

export const duplicateCommentOne = {
  id: "comment-dup-1",
  taskId: "task-duplicate-comments-1",
  userId: "user-owner-1",
  body: "Duplicate comment",
  createdAt: "2026-08-16T14:01:00.000Z",
};

export const duplicateCommentTwo = {
  id: "comment-dup-2",
  taskId: "task-duplicate-comments-1",
  userId: "user-owner-1",
  body: "Duplicate comment",
  createdAt: "2026-08-16T14:02:00.000Z",
};

export const duplicateCommentThree = {
  id: "comment-dup-3",
  taskId: "task-duplicate-comments-1",
  userId: "user-owner-1",
  body: "Duplicate comment",
  createdAt: "2026-08-16T14:03:00.000Z",
};
