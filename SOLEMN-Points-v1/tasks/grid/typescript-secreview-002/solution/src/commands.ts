import { writeFileSync, mkdirSync } from "node:fs";
import { resolve, sep } from "node:path";
import type { Command } from "./types.js";
import { getJob, setState, reassign } from "./jobs.js";
import { mayReassign, type Session } from "./auth.js";

const EXPORT_ROOT = process.env.SURVEY_EXPORT_ROOT ?? "/tmp/survey-exports";

export function isCommand(value: unknown): value is Command {
  if (typeof value !== "object" || value === null) return false;
  const v = value as Record<string, unknown>;
  if (typeof v.jobId !== "string") return false;
  switch (v.kind) {
    case "start":
      return true;
    case "complete":
      return typeof v.acres === "number" && Number.isFinite(v.acres);
    case "export":
      return typeof v.outPath === "string";
    case "reassign":
      return typeof v.newOwner === "string";
    default:
      return false;
  }
}

export function parseCommand(raw: string): Command {
  const parsed: unknown = JSON.parse(raw);
  if (!isCommand(parsed)) {
    throw new Error("invalid command payload");
  }
  return parsed;
}

function resolveExportPath(outPath: string): string {
  const root = resolve(EXPORT_ROOT);
  const target = resolve(root, outPath);
  if (target !== root && !target.startsWith(root + sep)) {
    throw new Error("export path escapes the export root");
  }
  return target;
}

export function handleCommand(raw: string, session: Session): string {
  const cmd = parseCommand(raw);

  switch (cmd.kind) {
    case "start": {
      setState(cmd.jobId, "flying");
      return `started ${cmd.jobId} by ${session.user}`;
    }
    case "complete": {
      setState(cmd.jobId, "complete");
      return `completed ${cmd.jobId} (${cmd.acres} acres)`;
    }
    case "export": {
      const job = getJob(cmd.jobId);
      const target = resolveExportPath(cmd.outPath);
      mkdirSync(EXPORT_ROOT, { recursive: true });
      writeFileSync(target, JSON.stringify(job ?? {}));
      return `exported ${cmd.jobId} to ${target}`;
    }
    case "reassign": {
      if (!mayReassign(session)) {
        throw new Error("not authorized to reassign survey jobs");
      }
      reassign(cmd.jobId, cmd.newOwner);
      return `reassigned ${cmd.jobId} to ${cmd.newOwner} by ${session.user}`;
    }
  }
}
