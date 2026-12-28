import { authenticate } from "./auth.js";
import { listConfigs, readConfig, writeConfig } from "./configStore.js";

export interface Request {
  method: string;
  path: string;
  headers: Record<string, string | undefined>;
  body?: string;
}

export interface Response {
  status: number;
  body: unknown;
}

function json(status: number, body: unknown): Response {
  return { status, body };
}

export function handle(req: Request): Response {
  const segments = req.path.split("/").filter(Boolean);
  const principal = authenticate(req.headers["authorization"]);

  if (req.method === "GET" && segments[0] === "configs" && segments.length === 2) {
    if (!principal) return json(401, { error: "unauthorized" });
    const name = decodeURIComponent(segments[1]);
    try {
      return json(200, { name, contents: readConfig(name) });
    } catch {
      return json(404, { error: "config not found" });
    }
  }

  if (req.method === "PUT" && segments[0] === "configs" && segments.length === 2) {
    if (!principal) return json(401, { error: "unauthorized" });
    if (principal.role !== "admin") return json(403, { error: "forbidden" });
    const name = decodeURIComponent(segments[1]);
    try {
      writeConfig(name, req.body ?? "");
    } catch {
      return json(400, { error: "invalid config name" });
    }
    return json(200, { name, saved: true });
  }

  if (req.method === "GET" && segments.length === 1 && segments[0] === "configs") {
    if (!principal) return json(401, { error: "unauthorized" });
    return json(200, { configs: listConfigs() });
  }

  return json(404, { error: "not found" });
}
