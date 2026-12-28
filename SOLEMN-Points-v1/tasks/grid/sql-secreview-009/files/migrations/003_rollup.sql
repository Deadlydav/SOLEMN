-- Hourly rollups so the dashboard can render without scanning raw metrics.

CREATE TABLE metric_rollups (
    dashboard_id INTEGER NOT NULL REFERENCES dashboards(id),
    metric_name  TEXT NOT NULL,
    bucket       TEXT NOT NULL,
    samples      INTEGER NOT NULL DEFAULT 0,
    total        REAL NOT NULL DEFAULT 0,
    PRIMARY KEY (dashboard_id, metric_name, bucket)
);

CREATE VIEW dashboard_latest AS
SELECT d.id AS dashboard_id, d.name AS dashboard_name,
       m.name AS metric_name, m.value, m.recorded_at
FROM dashboards d
JOIN metrics m ON m.dashboard_id = d.id
WHERE m.recorded_at = (
    SELECT MAX(m2.recorded_at) FROM metrics m2
    WHERE m2.dashboard_id = d.id AND m2.name = m.name
);

CREATE TRIGGER metrics_rollup
AFTER INSERT ON metrics
BEGIN
    INSERT INTO metric_rollups (dashboard_id, metric_name, bucket, samples, total)
    VALUES (NEW.dashboard_id, NEW.name,
            strftime('%Y-%m-%dT%H:00:00', NEW.recorded_at), 1, NEW.value)
    ON CONFLICT (dashboard_id, metric_name, bucket)
    DO UPDATE SET samples = samples + 1, total = total + NEW.value;
END;
