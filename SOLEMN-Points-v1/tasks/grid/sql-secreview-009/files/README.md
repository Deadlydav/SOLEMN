# Metrics Dashboard — database migrations

SQLite schema for the metrics dashboard service.

Migrations are applied in lexical order:

    sqlite3 metrics.db < migrations/001_init.sql
    sqlite3 metrics.db < migrations/002_seed.sql
    ...

- `001_init.sql` — core tables (users, dashboards, metrics, api_keys, sessions)
- `002_seed.sql` — bootstrap rows for a fresh install
- `003_rollup.sql` — hourly rollup table, latest-value view and rollup trigger

This repository is the source of truth for the production schema, so review any
change to the bootstrap data and column defaults carefully.
