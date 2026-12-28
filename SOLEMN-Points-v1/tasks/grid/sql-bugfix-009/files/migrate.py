#!/usr/bin/env python3
"""Apply pending SQL migrations to a SQLite inventory database."""
import argparse
import pathlib
import sqlite3
import sys


def discover(directory):
    migrations = []
    for path in sorted(pathlib.Path(directory).glob('*.sql')):
        version = int(path.name.split('_', 1)[0])
        migrations.append((version, path))
    return migrations


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--db', required=True, help='path to the SQLite database')
    parser.add_argument('--migrations', default='migrations')
    parser.add_argument('--target', type=int, default=None,
                        help='stop after this migration version')
    args = parser.parse_args(argv)

    conn = sqlite3.connect(args.db)
    conn.execute('PRAGMA foreign_keys=ON')
    conn.execute(
        'CREATE TABLE IF NOT EXISTS schema_migrations ('
        'version INTEGER PRIMARY KEY, '
        'applied_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP)'
    )
    conn.commit()

    applied = {row[0] for row in conn.execute('SELECT version FROM schema_migrations')}
    for version, path in discover(args.migrations):
        if version in applied:
            continue
        if args.target is not None and version > args.target:
            continue
        try:
            conn.executescript(path.read_text())
        except sqlite3.Error as exc:
            print(f'{path.name} failed: {exc}', file=sys.stderr)
            return 1
        conn.execute('INSERT INTO schema_migrations (version) VALUES (?)', (version,))
        conn.commit()
        print(f'applied {path.name}')

    conn.close()
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
