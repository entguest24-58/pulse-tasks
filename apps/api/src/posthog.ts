import { PostHog } from "posthog-node";

const disabled =
  process.env.POSTHOG_DISABLED === "true" ||
  process.env.POSTHOG_DISABLED === "1" ||
  !process.env.POSTHOG_API_KEY;

let client: PostHog | null = null;

function getClient(): PostHog | null {
  if (disabled) return null;
  if (!client) {
    client = new PostHog(process.env.POSTHOG_API_KEY as string, {
      host: process.env.POSTHOG_HOST || "https://us.i.posthog.com",
      flushAt: 1,
      flushInterval: 0,
    });
  }
  return client;
}

export function capture(distinctId: string, event: string, properties?: Record<string, unknown>): void {
  try {
    getClient()?.capture({ distinctId, event, properties: { ...properties, source: "pulse-tasks-api" } });
  } catch (err) {
    console.warn("posthog capture failed", err);
  }
}

export function identify(distinctId: string, properties: Record<string, unknown>): void {
  try {
    getClient()?.identify({ distinctId, properties });
  } catch (err) {
    console.warn("posthog identify failed", err);
  }
}

export async function shutdownPosthog(): Promise<void> {
  try {
    await client?.shutdown();
  } catch {
    /* ignore */
  }
}
