"""Query layer for the notes REST API."""

import sqlite3

from app import config


def connect():
    """Open a connection to the notes database."""
    return sqlite3.connect(config.DB_PATH)


def search_notes(conn, term):
    """Search note titles for `term` (used by GET /notes/search)."""
    sql = "SELECT id, title FROM notes WHERE title LIKE ?"
    return conn.execute(sql, ("%" + term + "%",)).fetchall()


def get_note(conn, note_id):
    """Fetch a single note row by primary key."""
    return conn.execute(
        "SELECT id, owner_id, title, body FROM notes WHERE id = ?", (note_id,)
    ).fetchone()


def notes_with_tag_counts(conn, owner_id):
    """INNER JOIN notes to their tags and count them per note."""
    sql = (
        "SELECT n.id, n.title, COUNT(nt.tag_id) AS tag_count "
        "FROM notes n "
        "INNER JOIN note_tags nt ON nt.note_id = n.id "
        "WHERE n.owner_id = ? "
        "GROUP BY n.id, n.title "
        "ORDER BY tag_count DESC, n.id"
    )
    return conn.execute(sql, (owner_id,)).fetchall()


def notes_with_optional_tags(conn, owner_id):
    """LEFT JOIN so untagged notes are still returned."""
    sql = (
        "SELECT n.id, n.title, t.name "
        "FROM notes n "
        "LEFT JOIN note_tags nt ON nt.note_id = n.id "
        "LEFT JOIN tags t ON t.id = nt.tag_id "
        "WHERE n.owner_id = ? "
        "ORDER BY n.id, t.name"
    )
    return conn.execute(sql, (owner_id,)).fetchall()
