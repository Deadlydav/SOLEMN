#!/bin/bash
cd /work
#!/usr/bin/env bash
set -euo pipefail
cd /work

python3 -m pytest -q tests >/tmp/pytest_out.txt 2>&1 || { cat /tmp/pytest_out.txt; exit 1; }

python3 - <<'PY'
import ast, csv, os, sys, tempfile

sys.path.insert(0, os.getcwd())

src = open("csvpipe/pipeline.py", encoding="utf-8").read()
tree = ast.parse(src)
funcs = [n for n in tree.body if isinstance(n, ast.FunctionDef)]


def is_gen(fn):
    return any(isinstance(n, (ast.Yield, ast.YieldFrom)) for n in ast.walk(fn))


gens = [f for f in funcs if is_gen(f)]
assert len(gens) >= 3, "need at least 3 generator functions, found %d" % len(gens)

rp = next((f for f in funcs if f.name == "run_pipeline"), None)
assert rp is not None, "run_pipeline is missing"
body_len = rp.end_lineno - rp.lineno - 1
assert body_len <= 12, "run_pipeline body is still too long: %d lines" % body_len

for f in funcs:
    n = f.end_lineno - f.lineno - 1
    assert n <= 30, "%s is still too long: %d lines" % (f.name, n)

assert src.count("float(") == 1, "amount parsing is still duplicated"
assert src.count("not in email") == 1, "email validation is still duplicated"

from csvpipe.pipeline import run_pipeline, count_valid_rows

tmp = tempfile.mkdtemp()
inp = os.path.join(tmp, "in.csv")
out = os.path.join(tmp, "out.csv")
rows = [
    ("3", "bob smith", "BOB@Example.com", "10.55"),
    ("1", "alice", "alice@example.com", "5"),
    ("1", "alice", "alice@example.com", "2.5"),
    ("", "ghost", "g@e.com", "1"),
    ("2", "", "no-name@e.com", "3"),
    ("4", "bad", "nope", "1"),
    ("5", "neg", "n@e.com", "-2"),
    ("6", "zero", "z@e.com", "0"),
]
with open(inp, "w", newline="", encoding="utf-8") as fh:
    w = csv.writer(fh)
    w.writerow(["id", "name", "email", "amount"])
    w.writerows(rows)

n = run_pipeline(inp, out)
assert n == 3, "expected 3 output rows, got %d" % n

with open(out, newline="", encoding="utf-8") as fh:
    got = fh.read()
expected = (
    "id,name,email,amount,count\r\n"
    "1,Alice,alice@example.com,7.5,2\r\n"
    "2,Unknown,no-name@e.com,3.0,1\r\n"
    "3,Bob Smith,bob@example.com,10.55,1\r\n"
)
assert got == expected, "unexpected output: %r" % got

assert count_valid_rows(inp) == 5, "count_valid_rows returned %d" % count_valid_rows(inp)
print("all checks passed")
PY

