-- Backup & file rotation: schema and seed data.
PRAGMA foreign_keys = ON;

DROP TABLE IF EXISTS archive_files;
DROP TABLE IF EXISTS backup_runs;
DROP TABLE IF EXISTS backup_jobs;
DROP TABLE IF EXISTS storage_targets;

CREATE TABLE storage_targets (
    target_id   INTEGER PRIMARY KEY,
    name        TEXT    NOT NULL,
    capacity_mb INTEGER NOT NULL
);

CREATE TABLE backup_jobs (
    job_id         INTEGER PRIMARY KEY,
    target_id      INTEGER NOT NULL REFERENCES storage_targets(target_id),
    name           TEXT    NOT NULL,
    retention_days INTEGER NOT NULL
);

CREATE TABLE backup_runs (
    run_id     INTEGER PRIMARY KEY,
    job_id     INTEGER NOT NULL REFERENCES backup_jobs(job_id),
    started_at TEXT    NOT NULL,
    status     TEXT    NOT NULL,
    size_mb    INTEGER NOT NULL
);

CREATE TABLE archive_files (
    file_id    INTEGER PRIMARY KEY,
    run_id     INTEGER NOT NULL REFERENCES backup_runs(run_id),
    path       TEXT    NOT NULL,
    size_mb    INTEGER NOT NULL,
    rotated_at TEXT
);

INSERT INTO storage_targets (target_id, name, capacity_mb) VALUES
    (1, 's3-primary',   500000),
    (2, 'nas-archive',  200000),
    (3, 'cold-glacier', 1000000);

INSERT INTO backup_jobs (job_id, target_id, name, retention_days) VALUES
    (1, 1, 'db-nightly',     30),
    (2, 1, 'files-nightly',  14),
    (3, 2, 'vm-weekly',      60),
    (4, 3, 'cold-archive',  365);

INSERT INTO backup_runs (run_id, job_id, started_at, status, size_mb) VALUES
    ( 1, 1, '2024-05-01', 'success',  1200),
    ( 2, 1, '2024-05-15', 'success',  1350),
    ( 3, 1, '2024-05-20', 'failed',      0),
    ( 4, 1, '2024-05-25', 'success',  1400),
    ( 5, 2, '2024-04-10', 'success',   800),
    ( 6, 2, '2024-04-20', 'partial',   500),
    ( 7, 2, '2024-05-02', 'failed',      0),
    ( 8, 3, '2024-03-01', 'success',  9000),
    ( 9, 3, '2024-04-01', 'success',  9500),
    (10, 4, '2023-12-01', 'success', 30000),
    (11, 4, '2024-01-01', 'success', 31000);

INSERT INTO archive_files (file_id, run_id, path, size_mb, rotated_at) VALUES
    (1,  1, '/backups/db/2024-05-01.tar',    1200, '2024-05-20'),
    (2,  2, '/backups/db/2024-05-15.tar',    1350, NULL),
    (3,  4, '/backups/db/2024-05-25.tar',    1400, NULL),
    (4,  5, '/backups/files/2024-04-10.tar',  800, '2024-05-10'),
    (5,  8, '/backups/vm/2024-03-01.tar',    9000, '2024-05-01'),
    (6, 10, '/backups/cold/2023-12-01.tar', 30000, NULL);
