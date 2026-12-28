INSERT INTO drones (id, model, status) VALUES
(1, 'DJI Mavic 3', 'in_mission'),
(2, 'DJI Phantom 4', 'in_mission'),
(3, 'Autel EVO II', 'in_mission');

INSERT INTO pilots (id, name) VALUES
(1, 'Alice Johnson'),
(2, 'Bob Smith');

INSERT INTO jobs (id, site, drone_id, pilot_id, status) VALUES
(1, 'North Ridge', 1, 1, 'queued'),
(2, 'South Valley', 2, 1, 'queued'),
(3, 'East Lake', 3, 2, 'queued');
