export type TaskStatus = "todo" | "in_progress" | "done";

export type User = {
  id: string;
  email: string;
  name: string;
  passwordHash: string;
  createdAt: string;
};

export type Task = {
  id: string;
  userId: string;
  title: string;
  description: string;
  status: TaskStatus;
  createdAt: string;
  updatedAt: string;
};

export type Comment = {
  id: string;
  taskId: string;
  userId: string;
  body: string;
  createdAt: string;
};

export type Database = {
  users: User[];
  tasks: Task[];
  comments: Comment[];
};
