import { test, expect } from "@playwright/test";
import { ExecutionRecorder } from "../../helpers/execution-recorder.js";
import { setupTaskDeletionCascadeScenario } from "../../helpers/mock-api.js";

test("All comments are deleted when the task owner deletes the task", async ({ page }, testInfo) => {
  const recorder = new ExecutionRecorder("comments_are_deleted_when_task_is_deleted", testInfo.title);

  await recorder.step("Set up task deletion cascade scenario", async () => {
    await setupTaskDeletionCascadeScenario(page, {
      taskId: "task-delete-1",
    });
  });

  await recorder.step("Open the application and confirm existing comment", async () => {
    await page.goto("/");
    await page.getByTestId("task-open-task-delete-1").click();
    const commentBodies = page.locator('[data-testid="comment-list"] .comment > div:first-child');
    await expect(commentBodies).toHaveCount(1);
    await expect(commentBodies.nth(0)).toHaveText("Comment to be deleted with task");
  });

  await recorder.step("Delete the task", async () => {
    await page.getByTestId("task-delete-task-delete-1").click();
    await expect(page.getByText("Select a task to add comments.")).toBeVisible();
    await expect(page.getByTestId("task-row-task-delete-1")).toHaveCount(0);
  });

  await recorder.step("Reload and verify deleted task and comments are inaccessible", async () => {
    await page.reload();
    await expect(page.getByTestId("task-row-task-delete-1")).toHaveCount(0);
    await expect(page.getByText("No tasks yet. Add one above.")).toBeVisible();
    await expect(page.getByTestId("comment-list")).toHaveCount(0);
  });

  console.log("CODEVALID_TEST_ASSERTION_OK:comments_are_deleted_when_task_is_deleted");
  await recorder.save(testInfo);
});
