"""Recurrence expansion implemented with generators."""
from __future__ import annotations

from datetime import date, timedelta
from typing import Iterator

FREQ_DELTA = {
    "DAILY": timedelta(days=1),
    "WEEKLY": timedelta(weeks=1),
    "MONTHLY": timedelta(days=30),
}


def expand(event: dict, limit: int = 100) -> Iterator[dict]:
    """Yield the occurrences of a recurring event.

    The generator stops after ``count`` occurrences (defaulting to ``limit``)
    and never yields more than ``limit`` items.
    """
    start = date.fromisoformat(event["start"])
    delta = FREQ_DELTA.get(event.get("freq", "DAILY"), timedelta(days=1))
    count = min(int(event.get("count", limit)), limit)
    current = start
    for _ in range(count):
        yield {"title": event["title"], "date": current.isoformat()}
        current += delta
