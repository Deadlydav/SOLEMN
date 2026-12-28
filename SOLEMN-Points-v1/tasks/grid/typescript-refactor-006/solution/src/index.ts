import { ingestLogs } from "./ingest";
import { Result } from "./result";
import { IngestReport } from "./types";

export * from "./result";
export * from "./types";
export { parseSeverity, validateRow, isAlerting, makeAlert, ingestLogs } from "./ingest";

export function runIngest(rows: unknown): Result<IngestReport, string> {
  return ingestLogs(rows);
}
