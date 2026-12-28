"""iCalendar (.ics) export helpers."""
from __future__ import annotations

import hashlib
import hmac
import os

from .recurrence import expand

FEED_SIGNING_KEY_ENV = "FEED_SIGNING_KEY"


def _signing_key() -> bytes:
    """Return the feed signing key from the environment."""
    key = os.environ.get(FEED_SIGNING_KEY_ENV)
    if not key:
        raise RuntimeError(f"{FEED_SIGNING_KEY_ENV} is not configured")
    return key.encode("utf-8")


def sign_feed(payload: str) -> str:
    """Return a hex signature for a subscription feed payload."""
    return hmac.new(
        _signing_key(),
        payload.encode("utf-8"),
        hashlib.sha256,
    ).hexdigest()


def to_ics(events) -> str:
    """Render a sequence of events as an iCalendar document."""
    lines = ["BEGIN:VCALENDAR", "VERSION:2.0"]
    for event in events:
        for occurrence in expand(event):
            lines.append("BEGIN:VEVENT")
            lines.append("SUMMARY:" + occurrence["title"])
            lines.append("DTSTART;VALUE=DATE:" + occurrence["date"].replace("-", ""))
            lines.append("END:VEVENT")
    lines.append("END:VCALENDAR")
    return "\r\n".join(lines) + "\r\n"
