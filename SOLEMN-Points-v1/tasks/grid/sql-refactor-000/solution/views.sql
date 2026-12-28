-- Reusable views for the backup reporting pipeline.

DROP VIEW IF EXISTS v_live_files;
DROP VIEW IF EXISTS v_stale_jobs;
DROP VIEW IF EXISTS v_job_run_summary;

CREATE VIEW v_live_files AS
SELECT f.file_id, f.path, f.size_mb, r.job_id, r.started_at
FROM archive_files f
JOIN backup_runs r ON r.run_id = f.run_id
WHERE f.rotated_at IS NULL;

-- One row per backup job with its run-level aggregates.
CREATE VIEW v_job_run_summary AS
SELECT j.job_id      AS job_id,
       j.name        AS job_name,
       j.retention_days AS retention_days,
       t.target_id   AS target_id,
       t.name        AS target_name,
       t.capacity_mb AS target_capacity_mb,
       COUNT(r.run_id) AS run_count,
       SUM(CASE WHEN r.status = 'success' THEN 1 ELSE 0 END) AS success_count,
       SUM(CASE WHEN r.status = 'failed'  THEN 1 ELSE 0 END) AS failed_count,
       COALESCE(SUM(r.size_mb), 0) AS total_size_mb,
       MAX(CASE WHEN r.status = 'success' THEN r.started_at END) AS last_success_at
FROM backup_jobs j
JOIN storage_targets t ON t.target_id = j.target_id
LEFT JOIN backup_runs r ON r.job_id = j.job_id
GROUP BY j.job_id, j.name, j.retention_days, t.target_id, t.name, t.capacity_mb;

-- Jobs whose newest successful run is older than retention + grace, or missing.
CREATE VIEW v_stale_jobs AS
SELECT job_name,
       retention_days,
       COALESCE(last_success_at, 'never') AS last_success_at
FROM v_job_run_summary
WHERE last_success_at IS NULL
   OR julianday('2024-06-01') - julianday(last_success_at) > retention_days + 7;
