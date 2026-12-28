export type Severity = "debug" | "info" | "warn" | "error" | "critical";

export interface LogEntry {
  timestamp: number;
  service: string;
  severity: Severity;
  message: string;
}

export interface Alert {
  service: string;
  severity: Severity;
  message: string;
  at: number;
}

export interface IngestReport {
  accepted: number;
  rejected: number;
  alerts: Alert[];
}
