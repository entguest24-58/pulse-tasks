import { test, expect } from "@playwright/test";
import { ExecutionRecorder } from "../../helpers/execution-recorder.js";
import { setupTaskCommentCreationScenario } from "../../helpers/mock-api.js";

test("User can add identical comments multiple times to the same task", async ({ page }, testInfo) => {
  const recorder = new ExecutionRecorder("user_can_add_same_comment_multiple_times", testInfo.title);

  await recorder.step("Set up duplicate comment scenario", async () => {
    await setupTaskCommentCreationScenario(page, {
      taskId: "task-duplicate-comments-1",
      createdCommentIds: ["comment-dup-1", "comment-dup-2", "comment-dup-3"],
    });
  });

  await recorder.step("Open the application and task", async () => {
    await page.goto("/");
    await page.getByTestId("task-open-task-duplicate-comments-1").click();
  });

  await recorder.step("Submit the same comment three times", async () => {
    await page.locator('[name="body"]').fill("Duplicate comment");
    await page.getByRole("button", { name: "Add comment" }).click();

    await page.locator('[name="body"]').fill("Duplicate comment");
    await page.getByRole("button", { name: "Add comment" }).click();

    await page.locator('[name="body"]').fill("Duplicate comment");
    await page.getByRole("button", { name: "Add comment" }).click();
  });

  await recorder.step("Verify three separate identical comments are shown in order", async () => {
    const commentBodies = page.locator('[data-testid="comment-list"] .comment > div:first-child');
    await expect(commentBodies).toHaveCount(3);
    await expect(commentBodies.nth(0)).toHaveText("Duplicate comment");
    await expect(commentBodies.nth(1)).toHaveText("Duplicate comment");
    await expect(commentBodies.nth(2)).toHaveText("Duplicate comment");

    const commentTimes = page.locator('[data-testid="comment-list"] .comment time');
    await expect(commentTimes).toHaveCount(3);
    await expect(commentTimes.nth(0)).toHaveText(new Date("2026-08-16T14:01:00.000Z").toLocaleString());
    await expect(commentTimes.nth(1)).toHaveText(new Date("2026-08-16T14:02:00.000Z").toLocaleString());
    await expect(commentTimes.nth(2)).toHaveText(new Date("2026-08-16T14:03:00.000Z").toLocaleString());
  });

  console.log("CODEVALID_TEST_ASSERTION_OK:user_can_add_same_comment_multiple_times");
  await recorder.save(testInfo);
});
