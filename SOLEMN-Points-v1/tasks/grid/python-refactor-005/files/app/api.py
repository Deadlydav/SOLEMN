"""Tiny in-memory REST-ish layer for the notes app."""

from app.validators import (
    ValidationError,
    is_valid_email,
    normalize_tag,
    search_notes,
    validate_note,
)

_NOTES = {}
_NEXT_ID = 1


def reset():
    global _NEXT_ID
    _NOTES.clear()
    _NEXT_ID = 1


def create_note(payload):
    global _NEXT_ID
    note = {"id": _NEXT_ID, **validate_note(payload)}
    _NOTES[_NEXT_ID] = note
    _NEXT_ID += 1
    return note


def update_note(note_id, payload):
    if note_id not in _NOTES:
        raise ValidationError("id", "not found")
    note = {"id": note_id, **validate_note(payload)}
    _NOTES[note_id] = note
    return note


def get_note(note_id):
    if note_id not in _NOTES:
        raise ValidationError("id", "not found")
    return _NOTES[note_id]


def add_tag(note_id, tag):
    note = get_note(note_id)
    if not isinstance(tag, str):
        raise ValidationError("tags", "each tag must be a string")
    tag = normalize_tag(tag)
    if tag not in note["tags"]:
        note["tags"].append(tag)
    return note


def assign(note_id, email):
    note = get_note(note_id)
    if not is_valid_email(email):
        raise ValidationError("assignee", "must be an email address")
    note["assignee"] = str(email).strip().lower()
    return note


def list_notes():
    return list(_NOTES.values())


def search(query):
    return search_notes(list(_NOTES.values()), query)
