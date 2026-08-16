import posthog from "posthog-js";

const key = import.meta.env.VITE_POSTHOG_KEY || "";
const host = import.meta.env.VITE_POSTHOG_HOST || "https://us.i.posthog.com";

export function initPosthog(): void {
  if (!key || key === "disabled") return;
  posthog.init(key, {
    api_host: host,
    person_profiles: "identified_only",
    capture_pageview: true,
    capture_pageleave: true,
    session_recording: {
      maskAllInputs: false,
      maskInputOptions: { password: true },
    },
  });
}

export function identifyUser(id: string, traits: { email: string; name: string }): void {
  try {
    posthog.identify(id, traits);
  } catch {
    /* ignore */
  }
}

export function resetUser(): void {
  try {
    posthog.reset();
  } catch {
    /* ignore */
  }
}

export function capture(event: string, properties?: Record<string, unknown>): void {
  try {
    posthog.capture(event, properties);
  } catch {
    /* ignore */
  }
}
