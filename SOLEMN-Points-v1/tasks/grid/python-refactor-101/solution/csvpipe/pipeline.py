"""CSV import/export pipeline for customer records."""
import csv
from collections import OrderedDict

from .io_utils import open_csv, write_csv

OUTPUT_FIELDS = ("id", "name", "email", "amount", "count")


def read_rows(input_path):
    """Yield raw dict rows from the input CSV."""
    with open_csv(input_path) as fh:
        reader = csv.DictReader(fh)
        for row in reader:
            yield row


def clean_rows(rows):
    """Yield normalised, valid rows from an iterator of raw rows."""
    for row in rows:
        rid = (row.get("id") or "").strip()
        if not rid:
            continue
        name = (row.get("name") or "").strip()
        email = (row.get("email") or "").strip().lower()
        amount_raw = (row.get("amount") or "").strip()
        if not amount_raw:
            continue
        try:
            amount = float(amount_raw)
        except ValueError:
            continue
        if amount < 0:
            continue
        if "@" not in email:
            continue
        if not name:
            name = "unknown"
        name = " ".join(part.capitalize() for part in name.split())
        yield {
            "id": rid,
            "name": name,
            "email": email,
            "amount": round(amount, 2),
        }


def aggregate_rows(rows):
    """Yield per-customer aggregates from an iterator of clean rows."""
    totals = OrderedDict()
    for row in rows:
        key = row["id"]
        if key not in totals:
            totals[key] = {
                "id": key,
                "name": row["name"],
                "email": row["email"],
                "amount": 0.0,
                "count": 0,
            }
        totals[key]["amount"] += row["amount"]
        totals[key]["count"] += 1
    for agg in totals.values():
        if agg["count"] < 1:
            continue
        if agg["amount"] <= 0:
            continue
        agg["amount"] = round(agg["amount"], 2)
        yield agg


def write_rows(output_path, rows):
    """Write aggregated rows to the output CSV."""
    write_csv(output_path, rows, fieldnames=list(OUTPUT_FIELDS))


def run_pipeline(input_path, output_path):
    rows = sorted(aggregate_rows(clean_rows(read_rows(input_path))), key=lambda r: r["id"])
    write_rows(output_path, rows)
    return len(rows)


def count_valid_rows(input_path):
    return sum(1 for _ in clean_rows(read_rows(input_path)))
