import csv
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from csvpipe.pipeline import count_valid_rows, run_pipeline


ROWS = [
    ("3", "bob smith", "BOB@Example.com", "10.55"),
    ("1", "alice", "alice@example.com", "5"),
    ("1", "alice", "alice@example.com", "2.5"),
    ("", "ghost", "g@e.com", "1"),
    ("2", "", "no-name@e.com", "3"),
    ("4", "bad", "nope", "1"),
    ("5", "neg", "n@e.com", "-2"),
    ("6", "zero", "z@e.com", "0"),
]


def _write_input(path):
    with open(path, "w", newline="", encoding="utf-8") as fh:
        writer = csv.writer(fh)
        writer.writerow(["id", "name", "email", "amount"])
        writer.writerows(ROWS)


def test_run_pipeline_writes_aggregated_rows(tmp_path):
    inp = tmp_path / "in.csv"
    out = tmp_path / "out.csv"
    _write_input(str(inp))

    written = run_pipeline(str(inp), str(out))

    assert written == 3
    with open(out, newline="", encoding="utf-8") as fh:
        lines = fh.read().splitlines()
    assert lines[0] == "id,name,email,amount,count"
    assert lines[1] == "1,Alice,alice@example.com,7.5,2"
    assert lines[2] == "2,Unknown,no-name@e.com,3.0,1"
    assert lines[3] == "3,Bob Smith,bob@example.com,10.55,1"


def test_count_valid_rows(tmp_path):
    inp = tmp_path / "in.csv"
    _write_input(str(inp))
    assert count_valid_rows(str(inp)) == 5
