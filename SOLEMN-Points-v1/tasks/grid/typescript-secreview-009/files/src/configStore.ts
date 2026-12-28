import fs from "node:fs";
import path from "node:path";

export const CONFIG_DIR =
  process.env.CONFIG_DIR ?? path.join(process.cwd(), "configs");

export function resolveConfigPath(name: string): string {
  return path.join(CONFIG_DIR, name);
}

export function readConfig(name: string): string {
  return fs.readFileSync(resolveConfigPath(name), "utf8");
}

export function writeConfig(name: string, contents: string): void {
  fs.writeFileSync(resolveConfigPath(name), contents, "utf8");
}

export function listConfigs(): string[] {
  return fs.readdirSync(CONFIG_DIR).filter((f) => f.endsWith(".json"));
}
