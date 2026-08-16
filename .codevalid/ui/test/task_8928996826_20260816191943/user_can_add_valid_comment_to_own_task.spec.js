import { test, expect } from "@playwright/test";
import { ExecutionRecorder } from "../../helpers/execution-recorder.js";
import { setupTaskCommentCreationScenario } from "../../helpers/mock-api.js";

test("Signed-in user can add a valid comment to a task they own", async ({ page }, testInfo) => {
  const recorder = new ExecutionRecorder("user_can_add_valid_comment_to_own_task", testInfo.title);

  await recorder.step("Set up authenticated task comment creation scenario", async () => {
    await setupTaskCommentCreationScenario(page, {
      taskId: "task-comment-create-1",
      createdCommentIds: ["comment-created-1"],
    });
  });

  await recorder.step("Open the application and owned task", async () => {
    await page.goto("/");
    await page.getByTestId("task-open-task-comment-create-1").click();
    await expect(page.getByTestId("task-detail")).toContainText("Commentable owner task");
  });

  await recorder.step("Submit a valid comment", async () => {
    await page.locator('[name="body"]').fill("This is a valid comment.");
    await page.getByRole("button", { name: "Add comment" }).click();
  });

  await recorder.step("Verify the new comment appears immediately with no validation error", async () => {
    const commentBodies = page.locator('[data-testid="comment-list"] .comment > div:first-child');
    await expect(commentBodies).toHaveCount(2);
    await expect(commentBodies.nth(0)).toHaveText("Existing owner comment");
    await expect(commentBodies.nth(1)).toHaveText("This is a valid comment.");

    const commentTimes = page.locator('[data-testid="comment-list"] .comment time');
    await expect(commentTimes.nth(1)).toHaveText(new Date("2026-08-16T12:05:00.000Z").toLocaleString());
    await expect(page.getByText("Comment body is required")).toHaveCount(0);
    await expect(page.locator('[name="body"]')).toHaveValue("");
  });

  console.log("CODEVALID_TEST_ASSERTION_OK:user_can_add_valid_comment_to_own_task");
  await recorder.save(testInfo);
});
