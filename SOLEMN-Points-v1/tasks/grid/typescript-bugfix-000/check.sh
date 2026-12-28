#!/bin/bash
cd /work
#!/usr/bin/env bash
set -uo pipefail
cd /work

cat > /work/.hidden-check.test.ts <<'EOF'
import assert from "node:assert/strict";
import { Directory } from "./src/directory";

function makeDir(): Directory {
  const d = new Directory();
  d.addUser({ id: "u1", name: "Alice", role: "admin", groups: [] });
  d.addUser({ id: "u2", name: "Bob", role: "member", groups: [] });
  d.addUser({ id: "u3", name: "Carol", role: "guest", groups: [] });
  d.addGroup({ id: "g1", name: "Ops", members: [] });
  d.addGroup({ id: "g2", name: "Dev", members: [] });
  return d;
}

let failed = 0;
function check(name: string, fn: () => void) {
  try { fn(); console.log("ok - " + name); }
  catch (e) { failed++; console.error("not ok - " + name + ": " + (e as Error).message); }
}

check("isAdmin only for admin role", () => {
  const d = makeDir();
  assert.equal(d.isAdmin("u1"), true);
  assert.equal(d.isAdmin("u2"), false);
  assert.equal(d.isAdmin("u3"), false);
  assert.equal(d.isAdmin("ghost"), false);
});

check("addUserToGroup rejects unknown ids", () => {
  const d = makeDir();
  assert.equal(d.addUserToGroup("u1", "missing"), false);
  assert.equal(d.addUserToGroup("missing", "g1"), false);
});

check("addUserToGroup keeps both sides in sync", () => {
  const d = makeDir();
  assert.equal(d.addUserToGroup("u1", "g1"), true);
  assert.deepEqual(d.listMembers("g1"), ["u1"]);
  assert.deepEqual(d.getGroupsOfUser("u1"), ["g1"]);
  d.addUserToGroup("u1", "g1");
  assert.deepEqual(d.listMembers("g1"), ["u1"]);
});

check("removeUserFromGroup removes the first member", () => {
  const d = makeDir();
  d.addUserToGroup("u1", "g1");
  d.addUserToGroup("u2", "g1");
  d.addUserToGroup("u3", "g1");
  assert.equal(d.removeUserFromGroup("u1", "g1"), true);
  assert.deepEqual(d.listMembers("g1"), ["u2", "u3"]);
  assert.deepEqual(d.getGroupsOfUser("u1"), []);
});

check("removeUserFromGroup is false when not a member", () => {
  const d = makeDir();
  assert.equal(d.removeUserFromGroup("u1", "g1"), false);
  assert.equal(d.removeUserFromGroup("ghost", "g1"), false);
});

check("listMembers on unknown group is empty", () => {
  const d = makeDir();
  assert.deepEqual(d.listMembers("missing"), []);
});

if (failed > 0) { console.error(failed + " hidden check(s) failed"); process.exit(1); }
console.log("all hidden checks passed");
EOF

tsx /work/.hidden-check.test.ts
status=$?
rm -f /work/.hidden-check.test.ts
exit $status

