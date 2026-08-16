import { test, expect } from "@playwright/test";
import { ExecutionRecorder } from "../../helpers/execution-recorder.js";
import { setupTaskCommentCreationScenario } from "../../helpers/mock-api.js";

test("Newly added comment is immediately displayed in the comment list without page reload", async ({ page }, testInfo) => {
  const recorder = new ExecutionRecorder("newly_added_comment_appears_immediately_after_submission", testInfo.title);

  await recorder.step("Set up immediate comment update scenario", async () => {
    await setupTaskCommentCreationScenario(page, {
      taskId: "task-immediate-comment-1",
      createdCommentIds: ["comment-immediate-2"],
    });
  });

  await recorder.step("Open application and selected task", async () => {
    await page.goto("/");
    await page.getByTestId("task-open-task-immediate-comment-1").click();
    const initialBodies = page.locator('[data-testid="comment-list"] .comment > div:first-child');
    await expect(initialBodies).toHaveCount(1);
    await expect(initialBodies.nth(0)).toHaveText("Existing comment before submission");
  });

  await recorder.step("Submit new comment and verify immediate UI update", async () => {
    await page.locator('[name="body"]').fill("New comment");
    await page.getByRole("button", { name: "Add comment" }).click();

    const bodies = page.locator('[data-testid="comment-list"] .comment > div:first-child');
    await expect(bodies).toHaveCount(2);
    await expect(bodies.nth(0)).toHaveText("Existing comment before submission");
    await expect(bodies.nth(1)).toHaveText("New comment");

    const times = page.locator('[data-testid="comment-list"] .comment time');
    await expect(times.nth(1)).toHaveText(new Date("2026-08-16T13:05:00.000Z").toLocaleString());
  });

  console.log("CODEVALID_TEST_ASSERTION_OK:newly_added_comment_appears_immediately_after_submission");
  await recorder.save(testInfo);
});
