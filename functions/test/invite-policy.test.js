const { test } = require("node:test");
const assert = require("node:assert/strict");
const { expiresAt, usable } = require("../invite-policy");
test("new invitation expires in 24 hours", () => {
  assert.equal(expiresAt(1000), 1000 + 24 * 60 * 60 * 1000);
});
test("expiry boundary rejects equality and rejects a used invitation", () => {
  assert.equal(usable({ usedBy: null, expiresAt: 2000 }, 1999), true);
  assert.equal(usable({ usedBy: null, expiresAt: 2000 }, 2000), false);
  assert.equal(usable({ usedBy: null, expiresAt: 2000 }, 2001), false);
  assert.equal(usable({ usedBy: "editor", expiresAt: 2000 }, 1000), false);
});
