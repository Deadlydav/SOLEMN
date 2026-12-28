"""Agenda iteration over several calendars."""
from __future__ import annotations

import heapq
from typing import Iterator

from .recurrence import expand
from .store import iter_events


def agenda(names: list[str], limit: int = 100) -> Iterator[dict]:
    """Yield occurrences from several calendar files in date order."""
    streams = []
    for name in names:
        occurrences = []
        for event in iter_events(name):
            occurrences.extend(expand(event, limit))
        streams.append(iter(sorted(occurrences, key=lambda occ: occ["date"])))
    for occurrence in heapq.merge(*streams, key=lambda occ: occ["date"]):
        yield occurrence
