"""CSV import/export pipeline for customer records."""
import csv

from .io_utils import open_csv, write_csv


def run_pipeline(input_path, output_path):
    rows_out = []
    with open_csv(input_path) as fh:
        reader = csv.DictReader(fh)
        for row in reader:
            if not row.get("id") or not row["id"].strip():
                continue
            rid = row["id"].strip()
            name = row.get("name", "").strip()
            email = row.get("email", "").strip().lower()
            amount_raw = row.get("amount", "").strip()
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
            parts = name.split()
            name = " ".join(p.capitalize() for p in parts)
            rows_out.append({
                "id": rid,
                "name": name,
                "email": email,
                "amount": round(amount, 2),
            })
    totals = {}
    for row in rows_out:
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
    out_rows = []
    for key in totals:
        agg = totals[key]
        if agg["count"] < 1:
            continue
        if agg["amount"] <= 0:
            continue
        agg["amount"] = round(agg["amount"], 2)
        out_rows.append(agg)
    out_rows.sort(key=lambda r: r["id"])
    write_csv(output_path, out_rows, fieldnames=["id", "name", "email", "amount", "count"])
    return len(out_rows)


def count_valid_rows(input_path):
    count = 0
    with open_csv(input_path) as fh:
        reader = csv.DictReader(fh)
        for row in reader:
            if not row.get("id") or not row["id"].strip():
                continue
            name = row.get("name", "").strip()
            email = row.get("email", "").strip().lower()
            amount_raw = row.get("amount", "").strip()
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
            count += 1
    return count
