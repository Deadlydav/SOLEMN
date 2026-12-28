import { Alert, IngestReport, LogEntry, Severity } from "./types";

const ALERT_WINDOW = 3;

export function parseSeverity(raw: string): Severity {
  if (raw === "debug") return "debug";
  if (raw === "info") return "info";
  if (raw === "warn") return "warn";
  if (raw === "error") return "error";
  if (raw === "critical") return "critical";
  throw new Error("unknown severity: " + raw);
}

export function ingestLogs(rows: unknown): IngestReport {
  if (!Array.isArray(rows)) {
    throw new Error("rows is not an array");
  }
  let accepted = 0;
  let rejected = 0;
  const alerts: Alert[] = [];
  for (let i = 0; i < rows.length; i++) {
    const row = rows[i] as any;
    try {
      if (!row || typeof row !== "object") {
        throw new Error("row is not an object");
      }
      if (typeof row.timestamp !== "number" || !isFinite(row.timestamp)) {
        throw new Error("bad timestamp");
      }
      if (typeof row.service !== "string" || row.service.length === 0) {
        throw new Error("bad service");
      }
      if (typeof row.message !== "string") {
        throw new Error("bad message");
      }
      const severity = parseSeverity(row.severity);
      const entry: LogEntry = {
        timestamp: row.timestamp,
        service: row.service,
        severity: severity,
        message: row.message,
      };
      accepted = accepted + 1;
      if (severity === "critical") {
        alerts.push({ service: entry.service, severity: severity, message: entry.message, at: entry.timestamp });
      } else if (severity === "error") {
        alerts.push({ service: entry.service, severity: severity, message: entry.message, at: entry.timestamp });
      } else if (severity === "warn") {
        if (entry.message.indexOf("timeout") >= 0) {
          alerts.push({ service: entry.service, severity: severity, message: entry.message, at: entry.timestamp });
        }
      }
    } catch (e) {
      rejected = rejected + 1;
    }
  }
  if (alerts.length > ALERT_WINDOW * 10) {
    alerts.length = ALERT_WINDOW * 10;
  }
  return { accepted: accepted, rejected: rejected, alerts: alerts };
}
