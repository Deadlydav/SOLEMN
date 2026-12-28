import { err, ok, Result } from "./result";
import { Alert, IngestReport, LogEntry, Severity } from "./types";

const ALERT_WINDOW = 3;
const MAX_ALERTS = ALERT_WINDOW * 10;

const SEVERITIES: Severity[] = ["debug", "info", "warn", "error", "critical"];

export function parseSeverity(raw: string): Result<Severity, string> {
  if (SEVERITIES.indexOf(raw as Severity) >= 0) {
    return ok(raw as Severity);
  }
  return err("unknown severity: " + raw);
}

export function validateRow(row: unknown): Result<LogEntry, string> {
  if (!row || typeof row !== "object") {
    return err("row is not an object");
  }
  const candidate = row as Record<string, unknown>;
  const timestamp = candidate.timestamp;
  const service = candidate.service;
  const message = candidate.message;
  if (typeof timestamp !== "number" || !isFinite(timestamp)) {
    return err("bad timestamp");
  }
  if (typeof service !== "string" || service.length === 0) {
    return err("bad service");
  }
  if (typeof message !== "string") {
    return err("bad message");
  }
  const severity = parseSeverity(candidate.severity as string);
  if (!severity.ok) {
    return err(severity.error);
  }
  return ok({
    timestamp: timestamp,
    service: service,
    severity: severity.value,
    message: message,
  });
}

export function isAlerting(entry: LogEntry): boolean {
  if (entry.severity === "critical" || entry.severity === "error") {
    return true;
  }
  return entry.severity === "warn" && entry.message.indexOf("timeout") >= 0;
}

export function makeAlert(entry: LogEntry): Alert {
  return {
    service: entry.service,
    severity: entry.severity,
    message: entry.message,
    at: entry.timestamp,
  };
}

export function ingestLogs(rows: unknown): Result<IngestReport, string> {
  if (!Array.isArray(rows)) {
    return err("rows is not an array");
  }
  let accepted = 0;
  let rejected = 0;
  const alerts: Alert[] = [];
  for (const row of rows) {
    const parsed = validateRow(row);
    if (!parsed.ok) {
      rejected = rejected + 1;
      continue;
    }
    accepted = accepted + 1;
    if (isAlerting(parsed.value)) {
      alerts.push(makeAlert(parsed.value));
    }
  }
  if (alerts.length > MAX_ALERTS) {
    alerts.length = MAX_ALERTS;
  }
  return ok({ accepted: accepted, rejected: rejected, alerts: alerts });
}
