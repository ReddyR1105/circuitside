const { test } = require("node:test");
const assert = require("node:assert/strict");
const { notifyOperation } = require("../notifications");
const operation = {
  tripId: "private-trip",
  actorId: "owner",
  eventId: "event-1",
};
function fixture() {
  const sent = [],
    states = {},
    registrations = {
      owner: "owner-fid",
      editor: "editor-fid",
      viewer: "viewer-fid",
    };
  let trip = { memberIds: ["owner", "editor", "viewer", "no-permission"] };
  const io = {
    getTrip: async () => trip,
    getRegistration: async (uid) => registrations[uid],
    getState: async (uid) => states[uid],
    saveState: async (uid, state) => {
      states[uid] = state;
    },
    forgetRegistration: async (uid, fid) => {
      if (registrations[uid] === fid) delete registrations[uid];
    },
    send: async (message) => {
      sent.push(message);
    },
  };
  return {
    io,
    sent,
    states,
    registrations,
    setTrip: (value) => {
      trip = value;
    },
  };
}
test("notification fixture selects registered peers and sends FIDs without private trip content", async () => {
  const f = fixture();
  const result = await notifyOperation(operation, f.io);
  assert.equal(result.sent, 2);
  assert.equal(result.skipped, 1);
  assert.deepEqual(
    f.sent.map((x) => x.fid),
    ["editor-fid", "viewer-fid"],
  );
  assert.ok(
    f.sent.every(
      (x) => !("token" in x) && !JSON.stringify(x).includes("private-trip"),
    ),
  );
  assert.deepEqual(f.sent[0].data, { eventId: "event-1" });
});
test("notification event replay skips completed sends", async () => {
  const f = fixture();
  await notifyOperation(operation, f.io);
  await notifyOperation(operation, f.io);
  assert.equal(f.sent.length, 2);
});
test("notification transient failure retries only failed recipient without erasing registration", async () => {
  const f = fixture();
  let failed = true;
  f.io.send = async (message) => {
    if (message.fid === "editor-fid" && failed)
      throw Object.assign(new Error("offline"), {
        code: "messaging/server-unavailable",
      });
    f.sent.push(message);
  };
  assert.equal((await notifyOperation(operation, f.io)).failed, 1);
  assert.equal(f.registrations.editor, "editor-fid");
  failed = false;
  await notifyOperation(operation, f.io);
  assert.equal(f.sent.length, 2);
});
test("notification expired registration is removed but refreshed registration survives", async () => {
  const f = fixture();
  f.io.send = async (message) => {
    if (message.fid === "editor-fid") {
      f.registrations.editor = "new-fid";
      throw Object.assign(new Error("expired"), {
        code: "messaging/registration-token-not-registered",
      });
    }
    throw Object.assign(new Error("expired"), {
      code: "messaging/registration-token-not-registered",
    });
  };
  const result = await notifyOperation(operation, f.io);
  assert.equal(result.expired, 2);
  assert.equal(f.registrations.editor, "new-fid");
  assert.equal(f.registrations.viewer, undefined);
});
test("notification revoked member, missing trip and malformed registration are skipped", async () => {
  const f = fixture();
  let reads = 0;
  f.io.getTrip = async () =>
    ++reads === 1 ? { memberIds: ["editor"] } : { memberIds: [] };
  assert.equal((await notifyOperation(operation, f.io)).sent, 0);
  f.io.getTrip = async () => undefined;
  assert.equal((await notifyOperation(operation, f.io)).sent, 0);
  f.io.getTrip = async () => ({ memberIds: ["editor"] });
  f.registrations.editor = { bad: "value" };
  assert.equal((await notifyOperation(operation, f.io)).sent, 0);
});
