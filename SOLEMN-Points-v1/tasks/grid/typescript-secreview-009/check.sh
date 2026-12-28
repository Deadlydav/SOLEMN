#!/bin/bash
cd /work
set -euo pipefail
cd /work

node - <<'NODE'
const fs = require("fs");
const planted = [
  { file: "src/auth.ts", line: 1, type: "hardcoded_secret" },
  { file: "src/configStore.ts", line: 8, type: "path_traversal" },
  { file: "src/server.ts", line: 35, type: "missing_authorization" },
];
const vocab = new Set(["hardcoded_secret", "path_traversal", "missing_authorization"]);
let raw;
try { raw = fs.readFileSync("findings.json", "utf8"); }
catch (e) { console.error("findings.json is missing"); process.exit(1); }
let findings;
try { findings = JSON.parse(raw); }
catch (e) { console.error("findings.json is not valid JSON"); process.exit(1); }
if (!Array.isArray(findings)) { console.error("findings.json must be an array"); process.exit(1); }
const norm = (p) => String(p).replace(/^\.\//, "");
for (const f of findings) {
  if (!f || typeof f.file !== "string" || typeof f.line !== "number" || typeof f.type !== "string") {
    console.error("bad finding entry:", JSON.stringify(f)); process.exit(1);
  }
  if (!vocab.has(f.type)) { console.error("unknown type:", f.type); process.exit(1); }
}
for (const p of planted) {
  const ok = findings.some(
    (f) => norm(f.file) === p.file && f.type === p.type && Math.abs(f.line - p.line) <= 3
  );
  if (!ok) { console.error("missing or inaccurate finding for", JSON.stringify(p)); process.exit(1); }
}
console.log("findings.json ok");
NODE

mkdir -p __check__
cat > __check__/check.ts <<'TS'
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "cfg-check-"));
process.env.CONFIG_DIR = tmp;
process.env.ADMIN_TOKEN = "rotated-admin-token-42";
fs.writeFileSync(path.join(tmp, "app.json"), '{"port":8080}');

const outside = path.join(tmp, "..", "secret-" + process.pid + ".txt");
fs.writeFileSync(outside, "TOP_SECRET_VALUE");

const { authenticate } = await import("../src/auth.js");
const { handle } = await import("../src/server.js");

const viewer = { authorization: "Bearer viewer-alice" };
const admin = { authorization: "Bearer rotated-admin-token-42" };

// normal read still works
const r1 = handle({ method: "GET", path: "/configs/app.json", headers: viewer });
assert.equal(r1.status, 200);
assert.equal((r1.body as any).contents, '{"port":8080}');

// listing still works
const r2 = handle({ method: "GET", path: "/configs", headers: viewer });
assert.equal(r2.status, 200);
assert.deepEqual((r2.body as any).configs, ["app.json"]);

// path traversal on read is blocked
const r3 = handle({
  method: "GET",
  path: "/configs/..%2F" + path.basename(outside),
  headers: viewer,
});
assert.notEqual(r3.status, 200);
assert.ok(!JSON.stringify(r3.body).includes("TOP_SECRET_VALUE"));

// unauthenticated access still rejected
assert.equal(handle({ method: "GET", path: "/configs/app.json", headers: {} }).status, 401);

// writes require the admin role
const r4 = handle({ method: "PUT", path: "/configs/new.json", headers: viewer, body: '{"a":1}' });
assert.equal(r4.status, 403);
assert.ok(!fs.existsSync(path.join(tmp, "new.json")));

// admin write still works
const r5 = handle({ method: "PUT", path: "/configs/new.json", headers: admin, body: '{"a":1}' });
assert.equal(r5.status, 200);
assert.equal(fs.readFileSync(path.join(tmp, "new.json"), "utf8"), '{"a":1}');

// path traversal on write is blocked
const pwned = "pwned-" + process.pid + ".txt";
const r6 = handle({ method: "PUT", path: "/configs/..%2F" + pwned, headers: admin, body: "x" });
assert.notEqual(r6.status, 200);
assert.ok(!fs.existsSync(path.join(tmp, "..", pwned)));

// the old hard-coded token no longer authenticates
assert.equal(authenticate("Bearer cfg_admin_9f3a1c7b2e4d5e6f"), null);
assert.equal(authenticate("Bearer rotated-admin-token-42")?.role, "admin");

// no hard-coded credential left in the auth module
const authSrc = fs.readFileSync(path.join(process.cwd(), "src", "auth.ts"), "utf8");
assert.ok(!authSrc.includes("cfg_admin_9f3a1c7b2e4d5e6f"));

console.log("all security checks passed");
TS

tsx __check__/check.ts

