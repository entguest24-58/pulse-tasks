import { test, expect } from "@playwright/test";
import { ExecutionRecorder } from "../../helpers/execution-recorder.js";
import { setupTaskCommentsViewScenario } from "../../helpers/mock-api.js";

test("Signed-in user can view all comments on a task they own", async ({ page }, testInfo) => {
  const recorder = new ExecutionRecorder("user_can_view_own_task_comments", testInfo.title);

  await recorder.step("Set up authenticated owner task comments scenario", async () => {
    await setupTaskCommentsViewScenario(page, {
      taskId: "task-comments-1",
      commentIdsInOrder: ["comment-1", "comment-2"],
    });
  });

  await recorder.step("Open the application", async () => {
    await page.goto("/");
    await expect(page.getByTestId("current-user")).toHaveText("Alex Owner");
    await expect(page.getByTestId("task-list")).toBeVisible();
  });

  await recorder.step("Open the owned task", async () => {
    await page.getByTestId("task-open-task-comments-1").click();
    await expect(page.getByTestId("task-detail")).toContainText("Owner task with comments");
  });

  await recorder.step("Verify comments are shown oldest first with body and timestamp", async () => {
    const commentBodies = page.locator('[data-testid="comment-list"] .comment > div:first-child');
    await expect(commentBodies).toHaveCount(2);
    await expect(commentBodies.nth(0)).toHaveText("First owner comment");
    await expect(commentBodies.nth(1)).toHaveText("Second owner comment");

    const commentTimes = page.locator('[data-testid="comment-list"] .comment time');
    await expect(commentTimes).toHaveCount(2);
    await expect(commentTimes.nth(0)).toHaveText(new Date("2026-08-16T10:00:00.000Z").toLocaleString());
    await expect(commentTimes.nth(1)).toHaveText(new Date("2026-08-16T11:00:00.000Z").toLocaleString());
  });

  console.log("CODEVALID_TEST_ASSERTION_OK:user_can_view_own_task_comments");
  await recorder.save(testInfo);
});
