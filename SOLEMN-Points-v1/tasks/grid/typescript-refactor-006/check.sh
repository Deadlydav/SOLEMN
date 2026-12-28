#!/bin/bash
cd /work
cd /work || exit 1

if [ ! -f src/result.ts ]; then
  echo "src/result.ts is missing"
  exit 1
fi

if grep -rn "throw new Error" src/*.ts >/dev/null 2>&1; then
  echo "throw new Error still present in src/"
  exit 1
fi

if grep -q "try {" src/ingest.ts 2>/dev/null; then
  echo "try/catch control flow still present in src/ingest.ts"
  exit 1
fi

pushes=$(grep -c "alerts.push" src/ingest.ts 2>/dev/null || true)
pushes=${pushes:-0}
if [ "$pushes" -gt 1 ]; then
  echo "duplicated alert-building block still present ($pushes pushes)"
  exit 1
fi

cat > /work/__check.ts <<'EOF'
import assert from "node:assert/strict";
import { ok, err, type Result } from "./src/result";
import { ingestLogs, parseSeverity, validateRow, isAlerting, makeAlert } from "./src/index";

let failures = 0;
function test(name: string, fn: () => void): void {
  try {
    fn();
    console.log("ok - " + name);
  } catch (e) {
    failures++;
    console.error("not ok - " + name);
    console.error(e);
  }
}

test("Result helpers build tagged unions", () => {
  const a: Result<number, string> = ok(1);
  assert.equal(a.ok, true);
  if (a.ok) assert.equal(a.value, 1);
  const b: Result<number, string> = err("nope");
  assert.equal(b.ok, false);
  if (!b.ok) assert.equal(b.error, "nope");
});

test("parseSeverity returns Result", () => {
  for (const s of ["debug", "info", "warn", "error", "critical"]) {
    const r = parseSeverity(s);
    assert.equal(r.ok, true, s);
    if (r.ok) assert.equal(r.value, s);
  }
  const bad = parseSeverity("nope");
  assert.equal(bad.ok, false);
  if (!bad.ok) assert.equal(bad.error, "unknown severity: nope");
});

test("validateRow reports the right errors", () => {
  const cases: Array<[unknown, string]> = [
    [null, "row is not an object"],
    [{ timestamp: NaN, service: "a", severity: "info", message: "m" }, "bad timestamp"],
    [{ timestamp: 1, service: "", severity: "info", message: "m" }, "bad service"],
    [{ timestamp: 1, service: "a", severity: "info", message: 5 }, "bad message"],
    [{ timestamp: 1, service: "a", severity: "bogus", message: "m" }, "unknown severity: bogus"],
  ];
  for (const [input, expected] of cases) {
    const r = validateRow(input);
    assert.equal(r.ok, false, JSON.stringify(input));
    if (!r.ok) assert.equal(r.error, expected);
  }
  const good = validateRow({ timestamp: 1, service: "a", severity: "info", message: "m" });
  assert.equal(good.ok, true);
  if (good.ok) {
    assert.deepEqual(good.value, { timestamp: 1, service: "a", severity: "info", message: "m" });
  }
});

test("ingestLogs aggregates and alerts", () => {
  const rows = [
    { timestamp: 1, service: "api", severity: "info", message: "hi" },
    { timestamp: 2, service: "api", severity: "error", message: "boom" },
    { timestamp: 3, service: "api", severity: "warn", message: "slow timeout" },
    { timestamp: 4, service: "api", severity: "warn", message: "slow" },
    { timestamp: 5, service: "api", severity: "critical", message: "down" },
    null,
    { timestamp: 6, service: "api", severity: "bogus", message: "x" },
  ];
  const r = ingestLogs(rows);
  assert.equal(r.ok, true);
  if (!r.ok) return;
  assert.equal(r.value.accepted, 5);
  assert.equal(r.value.rejected, 2);
  assert.equal(r.value.alerts.length, 3);
  assert.deepEqual(r.value.alerts.map((a) => a.severity), ["error", "warn", "critical"]);
  assert.deepEqual(r.value.alerts[1], {
    service: "api",
    severity: "warn",
    message: "slow timeout",
    at: 3,
  });
});

test("ingestLogs rejects non-array input", () => {
  const r = ingestLogs("nope");
  assert.equal(r.ok, false);
  if (!r.ok) assert.equal(r.error, "rows is not an array");
});

test("ingestLogs caps alerts at 30", () => {
  const rows = Array.from({ length: 40 }, (_, i) => ({
    timestamp: i,
    service: "svc",
    severity: "critical",
    message: "m" + i,
  }));
  const r = ingestLogs(rows);
  assert.equal(r.ok, true);
  if (!r.ok) return;
  assert.equal(r.value.accepted, 40);
  assert.equal(r.value.alerts.length, 30);
});

test("isAlerting and makeAlert", () => {
  const entry = { timestamp: 7, service: "svc", severity: "warn" as const, message: "db timeout" };
  assert.equal(isAlerting(entry), true);
  assert.equal(isAlerting({ ...entry, message: "all good" }), false);
  assert.deepEqual(makeAlert(entry), {
    service: "svc",
    severity: "warn",
    message: "db timeout",
    at: 7,
  });
});

if (failures > 0) {
  console.error(failures + " test(s) failed");
  process.exit(1);
}
console.log("all tests passed");
process.exit(0);
EOF

tsx /work/__check.ts
status=$?
rm -f /work/__check.ts
exit $status

