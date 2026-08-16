import { test, expect } from "@playwright/test";
import { ExecutionRecorder } from "../../helpers/execution-recorder.js";
import { setupNonexistentTaskScenario } from "../../helpers/mock-api.js";

test("User cannot view comments on a task that does not exist", async ({ page }, testInfo) => {
  const recorder = new ExecutionRecorder("user_cannot_view_comments_on_nonexistent_task", testInfo.title);

  await recorder.step("Set up nonexistent task scenario", async () => {
    await setupNonexistentTaskScenario(page, {
      taskId: "99999999",
    });
  });

  await recorder.step("Open the application", async () => {
    await page.goto("/");
    await expect(page.getByTestId("task-list")).toBeVisible();
  });

  await recorder.step("Attempt to open a nonexistent task from the mocked list", async () => {
    await page.getByTestId("task-open-99999999").click();
  });

  await recorder.step("Verify no comment list is revealed for the nonexistent task", async () => {
    await expect(page.getByTestId("task-detail")).toContainText("Select a task to add comments.");
    await expect(page.getByTestId("comment-list")).toHaveCount(0);
    await expect(page.getByText("No comments yet.")).toHaveCount(0);
  });

  console.log("CODEVALID_TEST_ASSERTION_OK:user_cannot_view_comments_on_nonexistent_task");
  await recorder.save(testInfo);
});
