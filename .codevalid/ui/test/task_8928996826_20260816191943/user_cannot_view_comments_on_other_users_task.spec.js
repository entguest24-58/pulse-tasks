import { test, expect } from "@playwright/test";
import { ExecutionRecorder } from "../../helpers/execution-recorder.js";
import { setupOtherUsersTaskScenario } from "../../helpers/mock-api.js";

test("User cannot view or add comments on a task owned by another user", async ({ page }, testInfo) => {
  const recorder = new ExecutionRecorder("user_cannot_view_comments_on_other_users_task", testInfo.title);

  await recorder.step("Set up other user's task scenario", async () => {
    await setupOtherUsersTaskScenario(page, {
      taskId: "task-other-user-1",
    });
  });

  await recorder.step("Open the application", async () => {
    await page.goto("/");
    await expect(page.getByTestId("task-list")).toBeVisible();
  });

  await recorder.step("Attempt to open another user's task", async () => {
    await page.getByTestId("task-open-task-other-user-1").click();
  });

  await recorder.step("Verify task comments are not revealed and add attempt cannot proceed", async () => {
    await expect(page.getByTestId("task-detail")).toContainText("Select a task to add comments.");
    await expect(page.locator('[name="body"]')).toHaveCount(0);
    await expect(page.getByRole("button", { name: "Add comment" })).toHaveCount(0);
    await expect(page.getByTestId("comment-list")).toHaveCount(0);
  });

  console.log("CODEVALID_TEST_ASSERTION_OK:user_cannot_view_comments_on_other_users_task");
  await recorder.save(testInfo);
});
