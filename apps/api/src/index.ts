import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import dotenv from "dotenv";
import cookieParser from "cookie-parser";
import cors from "cors";
import express from "express";
import { hashPassword } from "./auth.js";
import { findUserByEmail, withDb } from "./db.js";
import { shutdownPosthog } from "./posthog.js";
import { router } from "./routes.js";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
dotenv.config({ path: path.resolve(__dirname, "../../../.env") });
const PORT = Number(process.env.PORT || 6713);
const CORS_ORIGIN = process.env.CORS_ORIGIN || "http://localhost:5174";

function seedDemoUser(): void {
  if (findUserByEmail("alex@pulse.dev")) return;
  withDb((db) => {
    db.users.push({
      id: "11111111-1111-1111-1111-111111111111",
      email: "alex@pulse.dev",
      name: "Alex Rivera",
      passwordHash: hashPassword("Password123!"),
      createdAt: new Date().toISOString(),
    });
  });
  console.log("Seeded demo user alex@pulse.dev / Password123!");
}

const app = express();
app.use(
  cors({
    origin: CORS_ORIGIN.split(",").map((s) => s.trim()).filter(Boolean),
    credentials: true,
  }),
);
app.use(express.json({ limit: "1mb" }));
app.use(cookieParser());
app.get("/health", (_req, res) => {
  res.json({ ok: true, service: "pulse-tasks-api" });
});
app.use("/api", router);

const webDist = path.resolve(__dirname, "../../web/dist");
if (fs.existsSync(webDist)) {
  app.use(express.static(webDist));
  app.get("*", (req, res, next) => {
    if (req.path.startsWith("/api")) return next();
    res.sendFile(path.join(webDist, "index.html"));
  });
}

seedDemoUser();

const server = app.listen(PORT, "0.0.0.0", () => {
  console.log(`Pulse Tasks API listening on ${PORT}`);
});

async function shutdown(): Promise<void> {
  await shutdownPosthog();
  server.close(() => process.exit(0));
}

process.on("SIGTERM", () => void shutdown());
process.on("SIGINT", () => void shutdown());
