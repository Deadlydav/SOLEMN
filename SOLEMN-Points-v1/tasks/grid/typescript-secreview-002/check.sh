#!/bin/bash
cd /work
#!/usr/bin/env bash
set -euo pipefail
cd /work

node - <<'NODE'
const fs = require("fs");
const expected = [
  { file: "src/commands.ts", line: 10, type: "unsafe_deserialization" },
  { file: "src/commands.ts", line: 27, type: "path_traversal" },
  { file: "src/commands.ts", line: 33, type: "missing_authz" },
];
const allowed = new Set([
  "injection", "path_traversal", "hardcoded_secret", "weak_crypto",
  "missing_authz", "insecure_default", "unsafe_deserialization", "xss",
]);
let data;
try {
  data = JSON.parse(fs.readFileSync("findings.json", "utf8"));
} catch (err) {
  console.error("cannot read findings.json: " + err.message);
  process.exit(1);
}
if (!Array.isArray(data)) {
  console.error("findings.json must be a JSON array");
  process.exit(1);
}
for (const f of data) {
  if (!f || typeof f !== "object" || typeof f.file !== "string" ||
      typeof f.line !== "number" || typeof f.type !== "string") {
    console.error("each finding needs file (string), line (number), type (string)");
    process.exit(1);
  }
  if (!allowed.has(f.type)) {
    console.error("unknown finding type: " + f.type);
    process.exit(1);
  }
}
for (const e of expected) {
  const hit = data.some(
    (f) => f.type === e.type && f.file.endsWith(e.file) && Math.abs(f.line - e.line) <= 3
  );
  if (!hit) {
    console.error("missing finding: " + e.type + " in " + e.file + " near line " + e.line);
    process.exit(1);
  }
}
console.log("findings.json: ok");
NODE

rm -rf .check
mkdir -p .check
cat > .check/verify.ts <<'TS'
import assert from "node:assert/strict";
import { existsSync, rmSync } from "node:fs";
import { addJob, getJob, reset } from "../src/jobs.js";
import { handleCommand, parseCommand } from "../src/commands.js";
import type { Session } from "../src/auth.js";

const ROOT = process.env.SURVEY_EXPORT_ROOT!;
rmSync(ROOT, { recursive: true, force: true });
rmSync("/tmp/evil.json", { force: true });

const pilot: Session = { user: "dana", role: "pilot" };
const admin: Session = { user: "root", role: "admin" };

reset();
addJob({ id: "j1", site: "north-ridge", state: "pending", owner: "dana" });

// normal flow must keep working
assert.equal(handleCommand(JSON.stringify({ kind: "start", jobId: "j1" }), pilot), "started j1 by dana");
assert.equal(getJob("j1")!.state, "flying");
assert.equal(handleCommand(JSON.stringify({ kind: "complete", jobId: "j1", acres: 12.5 }), pilot), "completed j1 (12.5 acres)");
assert.equal(getJob("j1")!.state, "complete");
const exported = handleCommand(JSON.stringify({ kind: "export", jobId: "j1", outPath: "j1.json" }), pilot);
assert.ok(exported.includes("j1.json"));
assert.ok(existsSync(ROOT + "/j1.json"));
assert.equal(handleCommand(JSON.stringify({ kind: "reassign", jobId: "j1", newOwner: "sam" }), admin), "reassigned j1 to sam by root");
assert.equal(getJob("j1")!.owner, "sam");

// 1. malformed / unknown command payloads must be rejected
assert.throws(() => parseCommand('{"kind":"nuke","jobId":"j1"}'));
assert.throws(() => parseCommand('{"kind":"complete","jobId":"j1","acres":"lots"}'));
assert.throws(() => parseCommand('{"kind":"export","jobId":"j1"}'));
assert.throws(() => parseCommand('"just a string"'));
assert.throws(() => parseCommand("null"));

// 2. exports must not escape the export root
assert.throws(() => handleCommand(JSON.stringify({ kind: "export", jobId: "j1", outPath: "../evil.json" }), pilot));
assert.throws(() => handleCommand(JSON.stringify({ kind: "export", jobId: "j1", outPath: "/tmp/evil.json" }), pilot));
assert.ok(!existsSync("/tmp/evil.json"));

// 3. only admins may reassign jobs
assert.throws(() => handleCommand(JSON.stringify({ kind: "reassign", jobId: "j1", newOwner: "mallory" }), pilot));
assert.equal(getJob("j1")!.owner, "sam");

console.log("behaviour + security checks: ok");
TS

SURVEY_EXPORT_ROOT=/tmp/check-exports tsx .check/verify.ts
echo "ALL CHECKS PASSED"

