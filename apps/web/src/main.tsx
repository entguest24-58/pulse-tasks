import { StrictMode } from "react";
import { createRoot } from "react-dom/client";
import App from "./App";
import { initPosthog } from "./posthog";
import "./styles.css";

initPosthog();

createRoot(document.getElementById("root")!).render(
  <StrictMode>
    <App />
  </StrictMode>,
);
