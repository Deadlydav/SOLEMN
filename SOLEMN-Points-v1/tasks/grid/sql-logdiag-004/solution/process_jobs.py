import sqlite3
import sys

def get_altitude(drone_id):
    # Simulated telemetry readings
    altitudes = {1: 120.0, 2: 95.0, 3: 85.5}
    return altitudes.get(drone_id, 0.0)

def process(db_path):
    conn = sqlite3.connect(db_path)
    conn.execute("PRAGMA foreign_keys = ON")
    cur = conn.cursor()
    jobs = cur.execute("SELECT id, drone_id FROM jobs WHERE status = 'queued'").fetchall()
    for job_id, drone_id in jobs:
        altitude = get_altitude(drone_id)
        with conn:
            cur.execute(
                "INSERT INTO flight_logs (job_id, drone_id, altitude_m) VALUES (?, ?, ?)",
                (job_id, drone_id, altitude)
            )
            cur.execute("UPDATE jobs SET status = 'completed' WHERE id = ?", (job_id,))
            cur.execute("UPDATE drones SET status = 'available' WHERE id = ?", (drone_id,))
    conn.close()

if __name__ == "__main__":
    process(sys.argv[1] if len(sys.argv) > 1 else "survey.db")
