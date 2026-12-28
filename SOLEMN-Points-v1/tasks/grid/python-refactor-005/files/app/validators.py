"""Validation helpers for the notes API."""

import re
from datetime import date


class ValidationError(Exception):
    """Raised when a request payload is invalid."""

    def __init__(self, field, message):
        super().__init__(field + ": " + message)
        self.field = field
        self.message = message


def validate_note(payload):
    if not isinstance(payload, dict):
        raise ValidationError("body", "must be a JSON object")
    result = {}

    if "title" not in payload:
        raise ValidationError("title", "required")
    title = payload["title"]
    if not isinstance(title, str):
        raise ValidationError("title", "must be a string")
    title = title.strip()
    if len(title) < 3 or len(title) > 120:
        raise ValidationError("title", "must be 3-120 characters")
    if not re.match(r"^[A-Za-z0-9][A-Za-z0-9 _.,!?\-']*$", title):
        raise ValidationError("title", "invalid characters")
    result["title"] = title

    if "owner" not in payload:
        raise ValidationError("owner", "required")
    owner = payload["owner"]
    if not isinstance(owner, str):
        raise ValidationError("owner", "must be a string")
    owner = owner.strip().lower()
    if not re.match(r"^[^@\s]+@[^@\s]+\.[A-Za-z]{2,}$", owner):
        raise ValidationError("owner", "must be an email address")
    result["owner"] = owner

    tags = payload.get("tags", [])
    if not isinstance(tags, list):
        raise ValidationError("tags", "must be a list")
    if len(tags) > 5:
        raise ValidationError("tags", "at most 5 tags")
    clean_tags = []
    for tag in tags:
        if not isinstance(tag, str):
            raise ValidationError("tags", "each tag must be a string")
        tag = tag.strip().lower()
        if not re.match(r"^[a-z0-9][a-z0-9\-]{0,19}$", tag):
            raise ValidationError("tags", "invalid tag: " + tag)
        if tag in clean_tags:
            continue
        if len(clean_tags) >= 5:
            raise ValidationError("tags", "at most 5 tags")
        clean_tags.append(tag)
    result["tags"] = clean_tags

    due = payload.get("due")
    if due is not None:
        if not isinstance(due, str):
            raise ValidationError("due", "must be a string")
        due = due.strip()
        if not re.match(r"^\d{4}-\d{2}-\d{2}$", due):
            raise ValidationError("due", "must be YYYY-MM-DD")
        year, month, day = (int(part) for part in due.split("-"))
        if month < 1 or month > 12:
            raise ValidationError("due", "invalid month")
        if day < 1 or day > 31:
            raise ValidationError("due", "invalid day")
        try:
            date(year, month, day)
        except ValueError:
            raise ValidationError("due", "invalid date")
        result["due"] = due

    priority = payload.get("priority", "medium")
    if priority not in ("low", "medium", "high"):
        raise ValidationError("priority", "must be low, medium or high")
    result["priority"] = priority

    body = payload.get("body", "")
    if not isinstance(body, str):
        raise ValidationError("body", "must be a string")
    body = body.strip()
    if len(body) > 2000:
        raise ValidationError("body", "at most 2000 characters")
    result["body"] = body
    return result


def normalize_tag(tag):
    tag = tag.strip().lower()
    if not re.match(r"^[a-z0-9][a-z0-9\-]{0,19}$", tag):
        raise ValidationError("tags", "invalid tag: " + tag)
    return tag


def is_valid_email(value):
    return bool(re.match(r"^[^@\s]+@[^@\s]+\.[A-Za-z]{2,}$", str(value).strip().lower()))


def search_notes(notes, query):
    query = query.strip()
    if len(query) < 2:
        raise ValidationError("q", "query must be at least 2 characters")
    pattern = re.compile(re.escape(query), re.IGNORECASE)
    hits = []
    for note in notes:
        haystack = note["title"] + " " + note["body"]
        if pattern.search(haystack):
            hits.append(note)
        else:
            for tag in note["tags"]:
                if pattern.search(tag):
                    hits.append(note)
                    break
    return hits
