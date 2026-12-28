"""HTTP-ish handlers for the notes REST API."""

from app import db


def search_notes(conn, term):
    rows = db.search_notes(conn, term)
    return 200, [{"id": r[0], "title": r[1]} for r in rows]


def get_note(conn, note_id, current_user_id):
    """GET /notes/{id} -- returns a note the caller is allowed to read."""
    row = db.get_note(conn, note_id)
    if row is None:
        return 404, {"error": "not found"}
    _, owner_id, title, body = row
    if owner_id != current_user_id:
        return 404, {"error": "not found"}
    return 200, {"id": note_id, "title": title, "body": body}


def tag_report(conn, owner_id):
    rows = db.notes_with_tag_counts(conn, owner_id)
    return 200, [{"id": r[0], "title": r[1], "tag_count": r[2]} for r in rows]
