-- Sample inventory rows used for local development and migration testing.
INSERT INTO devices (id, hostname, mgmt_ip, device_type, site) VALUES
    (1, 'core-rtr-01', '10.0.0.1', 'router',       'ams-dc1'),
    (2, 'core-rtr-02', '10.0.0.2', 'router',       'ams-dc1'),
    (3, 'edge-sw-01',  '10.0.1.1', 'switch',       'fra-dc2'),
    (4, 'edge-fw-01',  '10.0.2.1', 'firewall',     'fra-dc2'),
    (5, 'lb-01',       '10.0.3.1', 'loadbalancer', NULL);

INSERT INTO interfaces (id, device_id, name, speed_mbps) VALUES
    (1,  1, 'xe-0/0/0', 10000),
    (2,  1, 'xe-0/0/1', 10000),
    (3,  2, 'xe-0/0/0', 10000),
    (4,  2, 'xe-0/0/1', 10000),
    (5,  3, 'ge-0/0/0', 1000),
    (6,  3, 'ge-0/0/1', 1000),
    (7,  3, 'ge-0/0/2', 1000),
    (8,  4, 'ge-0/0/0', 1000),
    (9,  4, 'ge-0/0/1', 1000),
    (10, 5, 'eth0',     25000),
    (11, 5, 'eth1',     25000),
    (12, 5, 'eth2',     25000);
