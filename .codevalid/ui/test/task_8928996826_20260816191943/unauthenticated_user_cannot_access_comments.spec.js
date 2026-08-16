import { test, expect } from "@playwright/test";
import { ExecutionRecorder } from "../../helpers/execution-recorder.js";
import { setupUnauthenticatedAppScenario } from "../../helpers/mock-api.js";

test("Unauthenticated user cannot view or add comments on any task", async ({ page }, testInfo) => {
  const recorder = new ExecutionRecorder("unauthenticated_user_cannot_access_comments", testInfo.title);

  await recorder.step("Set up unauthenticated scenario", async () => {
    await setupUnauthenticatedAppScenario(page, {
      taskId: "task-auth-required-1",
    });
  });

  await recorder.step("Open the application without logging in", async () => {
    await page.goto("/");
  });

  await recorder.step("Verify login UI is shown and no comments UI is available", async () => {
    await expect(page.getByRole("button", { name: "Sign in" })).toBeVisible();
    await expect(page.getByRole("button", { name: "Create account" })).toBeVisible();
    await expect(page.getByTestId("task-detail")).toHaveCount(0);
    await expect(page.getByText("No comments yet.")).toHaveCount(0);
    await expect(page.locator('[name="body"]')).toHaveCount(0);
  });

  console.log("CODEVALID_TEST_ASSERTION_OK:unauthenticated_user_cannot_access_comments");
  await recorder.save(testInfo);
});
