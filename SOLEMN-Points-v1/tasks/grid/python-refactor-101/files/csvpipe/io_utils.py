"""Small helpers around the stdlib csv module."""
import csv
from contextlib import contextmanager


@contextmanager
def open_csv(path):
    """Open a CSV file for reading, closing it afterwards."""
    fh = open(path, newline="", encoding="utf-8")
    try:
        yield fh
    finally:
        fh.close()


def write_csv(path, rows, fieldnames):
    """Write an iterable of dict rows to a CSV file."""
    with open(path, "w", newline="", encoding="utf-8") as fh:
        writer = csv.DictWriter(fh, fieldnames=fieldnames)
        writer.writeheader()
        for row in rows:
            writer.writerow(row)
