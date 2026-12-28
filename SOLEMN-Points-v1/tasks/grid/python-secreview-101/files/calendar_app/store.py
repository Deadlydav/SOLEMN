"""Persistent storage for calendar events."""
from __future__ import annotations

import os
import pickle
from typing import Iterable, Iterator

DATA_DIR = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", "data"))


def _data_path(name: str) -> str:
    """Resolve a calendar file name inside the data directory."""
    return os.path.join(DATA_DIR, name)


def load_events(name: str) -> list[dict]:
    """Load a calendar file from the data directory."""
    path = _data_path(name)
    with open(path, "rb") as fh:
        return pickle.load(fh)


def save_events(name: str, events: Iterable[dict]) -> None:
    """Persist a sequence of events under the given name."""
    path = _data_path(name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as fh:
        pickle.dump(list(events), fh)


def iter_events(name: str) -> Iterator[dict]:
    """Yield the stored events one at a time."""
    for event in load_events(name):
        yield event
