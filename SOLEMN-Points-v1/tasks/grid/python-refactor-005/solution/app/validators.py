"""Validation helpers for the notes API."""

import re
from datetime import date


class ValidationError(Exception):
    """Raised when a request payload is invalid."""

    def __init__(self, field, message):
        super().__init__(field + ": " + message)
        self.field = field
        self.message = message


MIN_TITLE_LEN = 3
MAX_TITLE_LEN = 120
MAX_TAGS = 5
MAX_BODY_LEN = 2000
MIN_MONTH = 1
MAX_MONTH = 12
MIN_DAY = 1
MAX_DAY = 31
MIN_QUERY_LEN = 2
DEFAULT_PRIORITY = "medium"
PRIORITIES = ("low", "medium", "high")

_TITLE_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9 _.,!?\-']*$")
_EMAIL_RE = re.compile(r"^[^@\s]+@[^@\s]+\.[A-Za-z]{2,}$")
_TAG_RE = re.compile(r"^[a-z0-9][a-z0-9\-]{0,19}$")
_DUE_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")


def _require(payload, field):
    if field not in payload:
        raise ValidationError(field, "required")
    return payload[field]


def _require_str(value, field, message):
    if not isinstance(value, str):
        raise ValidationError(field, message)
    return value


def _clean_title(payload):
    title = _require_str(_require(payload, "title"), "title", "must be a string").strip()
    if not MIN_TITLE_LEN <= len(title) <= MAX_TITLE_LEN:
        raise ValidationError("title", f"must be {MIN_TITLE_LEN}-{MAX_TITLE_LEN} characters")
    if not _TITLE_RE.match(title):
        raise ValidationError("title", "invalid characters")
    return title


def _clean_owner(payload):
    owner = _require_str(_require(payload, "owner"), "owner", "must be a string")
    owner = owner.strip().lower()
    if not _EMAIL_RE.match(owner):
        raise ValidationError("owner", "must be an email address")
    return owner


def _clean_tags(payload):
    tags = payload.get("tags", [])
    if not isinstance(tags, list):
        raise ValidationError("tags", "must be a list")
    if len(tags) > MAX_TAGS:
        raise ValidationError("tags", f"at most {MAX_TAGS} tags")
    clean = []
    for tag in tags:
        if not isinstance(tag, str):
            raise ValidationError("tags", "each tag must be a string")
        tag = normalize_tag(tag)
        if tag in clean:
            continue
        if len(clean) >= MAX_TAGS:
            raise ValidationError("tags", f"at most {MAX_TAGS} tags")
        clean.append(tag)
    return clean


def _clean_due(payload):
    due = payload.get("due")
    if due is None:
        return None
    due = _require_str(due, "due", "must be a string").strip()
    if not _DUE_RE.match(due):
        raise ValidationError("due", "must be YYYY-MM-DD")
    year, month, day = (int(part) for part in due.split("-"))
    if not MIN_MONTH <= month <= MAX_MONTH:
        raise ValidationError("due", "invalid month")
    if not MIN_DAY <= day <= MAX_DAY:
        raise ValidationError("due", "invalid day")
    try:
        date(year, month, day)
    except ValueError:
        raise ValidationError("due", "invalid date")
    return due


def _clean_priority(payload):
    priority = payload.get("priority", DEFAULT_PRIORITY)
    if priority not in PRIORITIES:
        raise ValidationError("priority", "must be low, medium or high")
    return priority


def _clean_body(payload):
    body = payload.get("body", "")
    if not isinstance(body, str):
        raise ValidationError("body", "must be a string")
    body = body.strip()
    if len(body) > MAX_BODY_LEN:
        raise ValidationError("body", f"at most {MAX_BODY_LEN} characters")
    return body


def validate_note(payload):
    if not isinstance(payload, dict):
        raise ValidationError("body", "must be a JSON object")
    result = {}
    result["title"] = _clean_title(payload)
    result["owner"] = _clean_owner(payload)
    result["tags"] = _clean_tags(payload)
    due = _clean_due(payload)
    if due is not None:
        result["due"] = due
    result["priority"] = _clean_priority(payload)
    result["body"] = _clean_body(payload)
    return result


def normalize_tag(tag):
    tag = tag.strip().lower()
    if not _TAG_RE.match(tag):
        raise ValidationError("tags", "invalid tag: " + tag)
    return tag


def is_valid_email(value):
    return bool(_EMAIL_RE.match(str(value).strip().lower()))


def _note_matches(note, text):
    if re.search(re.escape(text), note["title"] + " " + note["body"], re.IGNORECASE):
        return True
    return any(re.search(re.escape(text), tag, re.IGNORECASE) for tag in note["tags"])


def search_notes(notes, query):
    text = query.strip()
    if len(text) < MIN_QUERY_LEN:
        raise ValidationError("q", f"query must be at least {MIN_QUERY_LEN} characters")
    return [note for note in notes if _note_matches(note, text)]
