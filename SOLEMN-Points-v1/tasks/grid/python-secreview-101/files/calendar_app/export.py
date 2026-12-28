"""iCalendar (.ics) export helpers."""
from __future__ import annotations

import hashlib
import hmac

from .recurrence import expand

# Shared secret used to sign subscription feed URLs.
FEED_SIGNING_KEY = "s3cr3t-feed-key-2024"


def sign_feed(payload: str) -> str:
    """Return a hex signature for a subscription feed payload."""
    return hmac.new(
        FEED_SIGNING_KEY.encode("utf-8"),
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
