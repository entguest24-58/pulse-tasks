import { test, expect } from "@playwright/test";
import { ExecutionRecorder } from "../../helpers/execution-recorder.js";
import { setupTaskCommentsViewScenario } from "../../helpers/mock-api.js";

test("Comments are displayed in chronological order (oldest first) across multiple submissions", async ({ page }, testInfo) => {
  const recorder = new ExecutionRecorder("comment_order_is_chronological_oldest_first", testInfo.title);

  await recorder.step("Set up ordered comments scenario", async () => {
    await setupTaskCommentsViewScenario(page, {
      taskId: "task-ordered-comments-1",
      commentIdsInOrder: ["comment-order-1", "comment-order-2", "comment-order-3"],
    });
  });

  await recorder.step("Open the application and task", async () => {
    await page.goto("/");
    await page.getByTestId("task-open-task-ordered-comments-1").click();
  });

  await recorder.step("Verify top-to-bottom chronological order", async () => {
    const commentBodies = page.locator('[data-testid="comment-list"] .comment > div:first-child');
    await expect(commentBodies).toHaveCount(3);
    await expect(commentBodies.nth(0)).toHaveText("Oldest comment");
    await expect(commentBodies.nth(1)).toHaveText("Middle comment");
    await expect(commentBodies.nth(2)).toHaveText("Newest existing comment");
  });

  console.log("CODEVALID_TEST_ASSERTION_OK:comment_order_is_chronological_oldest_first");
  await recorder.save(testInfo);
});
