import assert from "node:assert/strict";
import { Directory } from "../src/directory";

function makeDir(): Directory {
  const d = new Directory();
  d.addUser({ id: "u1", name: "Alice", role: "admin", groups: [] });
  d.addUser({ id: "u2", name: "Bob", role: "member", groups: [] });
  d.addGroup({ id: "g1", name: "Ops", members: [] });
  return d;
}

let failed = 0;
function check(name: string, fn: () => void) {
  try {
    fn();
    console.log("ok - " + name);
  } catch (err) {
    failed++;
    console.error("not ok - " + name + ": " + (err as Error).message);
  }
}

check("isAdmin is true only for admins", () => {
  const d = makeDir();
  assert.equal(d.isAdmin("u1"), true);
  assert.equal(d.isAdmin("u2"), false);
});

check("addUserToGroup with unknown group returns false", () => {
  const d = makeDir();
  assert.equal(d.addUserToGroup("u1", "missing"), false);
});

check("addUserToGroup links both sides", () => {
  const d = makeDir();
  assert.equal(d.addUserToGroup("u1", "g1"), true);
  assert.deepEqual(d.listMembers("g1"), ["u1"]);
  assert.deepEqual(d.getGroupsOfUser("u1"), ["g1"]);
});

check("removeUserFromGroup handles first member", () => {
  const d = makeDir();
  d.addUserToGroup("u1", "g1");
  d.addUserToGroup("u2", "g1");
  assert.equal(d.removeUserFromGroup("u1", "g1"), true);
  assert.deepEqual(d.listMembers("g1"), ["u2"]);
});

if (failed > 0) {
  console.error(failed + " test(s) failed");
  process.exit(1);
}
console.log("all tests passed");
