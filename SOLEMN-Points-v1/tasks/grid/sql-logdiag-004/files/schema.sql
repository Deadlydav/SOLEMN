PRAGMA foreign_keys = ON;

CREATE TABLE drones (
    id INTEGER PRIMARY KEY,
    model TEXT NOT NULL,
    status TEXT NOT NULL CHECK (status IN ('available', 'in_mission', 'maintenance'))
);

CREATE TABLE pilots (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL
);

CREATE TABLE jobs (
    id INTEGER PRIMARY KEY,
    site TEXT NOT NULL,
    drone_id INTEGER NOT NULL REFERENCES drones(id),
    pilot_id INTEGER NOT NULL REFERENCES pilots(id),
    status TEXT NOT NULL CHECK (status IN ('queued', 'flying', 'processing', 'completed', 'cancelled')),
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE flight_logs (
    id INTEGER PRIMARY KEY,
    job_id INTEGER NOT NULL REFERENCES jobs(id),
    drone_id INTEGER NOT NULL REFERENCES drones(id),
    altitude_m REAL NOT NULL CHECK (altitude_m > 0),
    logged_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
