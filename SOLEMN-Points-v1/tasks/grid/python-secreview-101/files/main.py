"""Command line entry point for the calendar app."""
from __future__ import annotations

import sys

from calendar_app.export import sign_feed, to_ics
from calendar_app.schedule import agenda
from calendar_app.store import load_events, save_events


def main(argv: list[str]) -> int:
    if len(argv) < 2:
        print("usage: main.py <command> [args]")
        return 2
    command = argv[1]
    if command == "export":
        events = load_events(argv[2])
        sys.stdout.write(to_ics(events))
        return 0
    if command == "sign":
        print(sign_feed(argv[2]))
        return 0
    if command == "agenda":
        for occurrence in agenda(argv[2:]):
            print(occurrence["date"], occurrence["title"])
        return 0
    print("unknown command: " + command)
    return 2


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
