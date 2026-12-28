"""Persistent storage for calendar events."""
from __future__ import annotations

import json
import os
from typing import Iterable, Iterator

DATA_DIR = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", "data"))


def _data_path(name: str) -> str:
    """Resolve a calendar file name inside the data directory."""
    if not name or os.path.isabs(name) or "/" in name or "\\" in name:
        raise ValueError(f"invalid calendar name: {name!r}")
    path = os.path.normpath(os.path.join(DATA_DIR, name))
    if os.path.commonpath([DATA_DIR, path]) != DATA_DIR:
        raise ValueError(f"invalid calendar name: {name!r}")
    return path


def load_events(name: str) -> list[dict]:
    """Load a calendar file from the data directory."""
    path = _data_path(name)
    with open(path, "r", encoding="utf-8") as fh:
        data = json.load(fh)
    if not isinstance(data, list):
        raise ValueError("calendar file must contain a list of events")
    return data


def save_events(name: str, events: Iterable[dict]) -> None:
    """Persist a sequence of events under the given name."""
    path = _data_path(name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(list(events), fh)


def iter_events(name: str) -> Iterator[dict]:
    """Yield the stored events one at a time."""
    for event in load_events(name):
        yield event
