import { test, expect } from "@playwright/test";
import { ExecutionRecorder } from "../../helpers/execution-recorder.js";
import { setupTaskCommentValidationScenario } from "../../helpers/mock-api.js";

test("User cannot add a comment with empty or whitespace-only body", async ({ page }, testInfo) => {
  const recorder = new ExecutionRecorder("user_cannot_add_empty_comment", testInfo.title);

  await recorder.step("Set up whitespace validation scenario", async () => {
    await setupTaskCommentValidationScenario(page, {
      taskId: "task-comment-validation-1",
      errorMessage: "Comment body is required",
    });
  });

  await recorder.step("Open the application and select the owned task", async () => {
    await page.goto("/");
    await page.getByTestId("task-open-task-comment-validation-1").click();
    await expect(page.getByTestId("task-detail")).toContainText("Validation task");
  });

  await recorder.step("Attempt to submit whitespace-only comment", async () => {
    await page.locator('[name="body"]').fill("   ");
    await page.getByRole("button", { name: "Add comment" }).click();
  });

  await recorder.step("Verify submission is rejected and no new comment appears", async () => {
    await expect(page.locator('[name="body"]')).toHaveValue("   ");
    const commentBodies = page.locator('[data-testid="comment-list"] .comment > div:first-child');
    await expect(commentBodies).toHaveCount(0);
    await expect(page.getByText("No comments yet.")).toBeVisible();
    await expect(page.getByText("Comment body is required")).toHaveCount(0);
  });

  console.log("CODEVALID_TEST_ASSERTION_OK:user_cannot_add_empty_comment");
  await recorder.save(testInfo);
});
