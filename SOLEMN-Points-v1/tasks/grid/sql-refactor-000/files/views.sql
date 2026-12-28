-- Reusable views for the backup reporting pipeline.

DROP VIEW IF EXISTS v_live_files;

CREATE VIEW v_live_files AS
SELECT f.file_id, f.path, f.size_mb, r.job_id, r.started_at
FROM archive_files f
JOIN backup_runs r ON r.run_id = f.run_id
WHERE f.rotated_at IS NULL;
