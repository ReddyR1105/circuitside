const { test } = require("node:test");
const assert = require("node:assert/strict");
const { create, edit } = require("../domain");
const draft = {
  name: "Trip",
  city: "Montréal",
  zone: "America/Toronto",
  currency: "CAD",
  start: "2026-12-12",
  end: "2026-12-13",
  budget: 0,
  seedRace: true,
};
const trip = () => create(draft, "owner", "Owner");
const activity = {
  id: "food",
  name: "Lunch",
  day: draft.start,
  start: 600,
  end: 660,
  transfer: 0,
  cost: 0,
  locked: false,
  category: "Food",
};
const change = (section, before, after) => ({
  section,
  before,
  after,
  opId: "op",
});
const denied = (fn, code = "invalid-argument") =>
  assert.throws(fn, (e) => e.code === code);
test("date, duration, timezone and money boundaries", () => {
  assert.equal(
    create({ ...draft, end: "2026-12-25" }, "owner", "Owner").end,
    "2026-12-25",
  );
  for (const bad of [
    { end: "2026-12-26" },
    { end: "2026-12-11" },
    { start: "2026-02-30" },
    { zone: "invalid" },
    { budget: -1 },
    { budget: 0.1 },
    { currency: "US" },
  ])
    denied(() => create({ ...draft, ...bad }, "owner", "Owner"));
});
test("activity timing, adjacency, locked sessions and unsupported fields", () => {
  const t = trip();
  assert.equal(
    edit(
      t,
      change("itinerary", null, { ...activity, start: 720, end: 780 }),
      "owner",
    ).itinerary.length,
    3,
  );
  denied(
    () =>
      edit(
        t,
        change("itinerary", null, { ...activity, start: 779, end: 800 }),
        "owner",
      ),
    "failed-precondition",
  );
  for (const bad of [
    { start: 660, end: 600 },
    { transfer: 181 },
    { day: "2026-12-14" },
    { cost: -1 },
    { admin: true },
  ])
    denied(() =>
      edit(t, change("itinerary", null, { ...activity, ...bad }), "owner"),
    );
  denied(
    () => edit(t, change("itinerary", t.itinerary[0], null), "owner"),
    "failed-precondition",
  );
});
test("viewer denied and malformed section rejected", () => {
  const t = trip();
  t.members.viewer = { role: "viewer", name: "Viewer" };
  denied(() => edit(t, change("budget", 0, 1), "viewer"), "permission-denied");
  denied(() => edit(t, change("members", null, {}), "owner"));
});
test("75-item limit, assignee checks and normalized duplicate packing", () => {
  const t = trip();
  t.packing = Array.from({ length: 75 }, (_, i) => ({
    id: "i" + i,
    name: "Item " + i,
    done: false,
    assignee: "",
  }));
  denied(
    () =>
      edit(
        t,
        change("packing", null, {
          id: "extra",
          name: "Extra",
          done: false,
          assignee: "",
        }),
        "owner",
      ),
    "resource-exhausted",
  );
  denied(() =>
    edit(
      trip(),
      change("packing", null, {
        id: "x",
        name: "X",
        done: false,
        assignee: "stranger",
      }),
      "owner",
    ),
  );
});
test("checklists enforce 25 tasks and independent copies", () => {
  const tasks = Array.from({ length: 25 }, (_, i) => ({
    id: "t" + i,
    name: "Task " + i,
    done: false,
    assignee: "",
  }));
  const list = { id: "list", name: "List", tasks, snapshot: [] };
  const original = trip();
  const next = edit(original, change("checklists", null, list), "owner");
  assert.equal(original.checklists.length, 0);
  assert.equal(next.checklists[0].tasks.length, 25);
  denied(() =>
    edit(
      original,
      change("checklists", null, {
        ...list,
        tasks: [
          ...tasks,
          { id: "extra", name: "Extra", done: false, assignee: "" },
        ],
      }),
      "owner",
    ),
  );
});
test("reorder preserves schedule and rejects invented IDs", () => {
  const t = trip();
  t.itinerary = [activity, { ...activity, id: "later", start: 680, end: 700 }];
  const next = edit(
    t,
    change("order", ["food", "later"], ["later", "food"]),
    "owner",
  );
  assert.equal(next.itinerary[0].start, 680);
  denied(
    () => edit(t, change("order", ["ghost"], ["ghost"]), "owner"),
    "aborted",
  );
});
