import { ingestLogs } from "./ingest";
import { IngestReport } from "./types";

export * from "./types";
export { parseSeverity, ingestLogs } from "./ingest";

export function runIngest(rows: unknown): IngestReport {
  return ingestLogs(rows);
}
