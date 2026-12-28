import { writeFileSync, mkdirSync } from "node:fs";
import { join } from "node:path";
import type { Command } from "./types.js";
import { getJob, setState, reassign } from "./jobs.js";
import type { Session } from "./auth.js";

const EXPORT_ROOT = process.env.SURVEY_EXPORT_ROOT ?? "/tmp/survey-exports";

export function parseCommand(raw: string): Command {
  return JSON.parse(raw) as Command;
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
      const target = join(EXPORT_ROOT, cmd.outPath);
      mkdirSync(EXPORT_ROOT, { recursive: true });
      writeFileSync(target, JSON.stringify(job ?? {}));
      return `exported ${cmd.jobId} to ${target}`;
    }
    case "reassign": {
      reassign(cmd.jobId, cmd.newOwner);
      return `reassigned ${cmd.jobId} to ${cmd.newOwner} by ${session.user}`;
    }
    default:
      return "unknown command";
  }
}
