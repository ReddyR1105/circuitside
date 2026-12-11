"use strict";
const { isDeepStrictEqual: same } = require("node:util");
const { HttpsError } = require("firebase-functions/v2/https");
function check(ok, message, code = "invalid-argument") {
  if (!ok) throw new HttpsError(code, message);
}
function fields(x, keys) {
  check(
    x &&
      typeof x === "object" &&
      !Array.isArray(x) &&
      Object.keys(x).every((k) => keys.includes(k)),
    "Unexpected fields.",
  );
}
function text(x, max = 80) {
  check(
    typeof x === "string" && x.trim().length > 0 && x.length <= max,
    "Invalid text.",
  );
  return x.trim();
}
function id(x) {
  check(
    typeof x === "string" && /^[a-zA-Z0-9_-]{1,48}$/.test(x),
    "Invalid ID.",
  );
  return x;
}
function integer(x, min, max) {
  check(
    Number.isSafeInteger(x) && x >= min && x <= max,
    "Integer outside allowed range.",
  );
  return x;
}
function date(x) {
  check(
    typeof x === "string" &&
      /^\d{4}-\d{2}-\d{2}$/.test(x) &&
      !isNaN(Date.parse(x)) &&
      new Date(x).toISOString().slice(0, 10) === x,
    "Invalid date.",
  );
  return x;
}
function role(t, uid, roles = ["owner", "editor", "viewer"]) {
  check(
    roles.includes(t.members[uid]?.role),
    "Your trip role does not permit this action.",
    "permission-denied",
  );
}
const categories = ["Motorsport", "Food", "Culture", "Outdoors", "Travel"];
function create(d, uid, name) {
  fields(d, [
    "name",
    "city",
    "zone",
    "currency",
    "start",
    "end",
    "budget",
    "seedRace",
  ]);
  const start = date(d.start),
    end = date(d.end),
    span = (Date.parse(end) - Date.parse(start)) / 86400000;
  check(span >= 0 && span <= 13, "Choose a trip of 1 to 14 days.");
  text(d.zone, 50);
  try {
    new Intl.DateTimeFormat("en", { timeZone: d.zone });
  } catch {
    check(false, "Invalid IANA time zone.");
  }
  check(
    typeof d.currency === "string" && /^[A-Z]{3}$/.test(d.currency),
    "Invalid currency.",
  );
  check(typeof d.seedRace === "boolean", "seedRace must be boolean.");
  const race = (id, name, day, start, end) => ({
    id,
    name,
    day,
    start,
    end,
    category: "Motorsport",
    cost: 0,
    transfer: 0,
    locked: true,
  });
  return {
    name: text(d.name),
    city: text(d.city, 60),
    zone: d.zone,
    currency: d.currency,
    start,
    end,
    budget: integer(d.budget, 0, 100000000),
    members: { [uid]: { name: text(name, 40), role: "owner" } },
    memberIds: [uid],
    version: 1,
    itinerary: d.seedRace
      ? [
          race("race-practice", "Practice · sample", start, 780, 840),
          race("race-main", "Grand Prix · sample", end, 840, 960),
        ]
      : [],
    packing: [],
    checklists: [],
  };
}
function validateItem(t, section, item, entries) {
  fields(item, [
    "id",
    "name",
    ...{
      itinerary: [
        "day",
        "start",
        "end",
        "category",
        "cost",
        "transfer",
        "locked",
      ],
      packing: ["done", "assignee"],
      checklists: ["tasks", "snapshot"],
    }[section],
  ]);
  id(item.id);
  text(item.name);
  const assignee = (x) =>
    check(
      x === "" || (typeof x === "string" && Object.hasOwn(t.members, x)),
      "Assignee must be a current member.",
    );
  if (section === "itinerary") {
    const day = date(item.day);
    check(day >= t.start && day <= t.end, "Date outside trip.");
    integer(item.start, 0, 1439);
    integer(item.end, 1, 1440);
    integer(item.transfer, 0, 180);
    integer(item.cost, 0, 100000000);
    check(
      item.locked === false && categories.includes(item.category),
      "Invalid activity or locked race.",
    );
    check(
      item.start < item.end &&
        item.start >= item.transfer &&
        item.end + item.transfer <= 1440,
      "Activity and travel must fit within a day.",
    );
    check(
      !entries.some(
        (e) =>
          e.id !== item.id &&
          e.day === day &&
          item.start - item.transfer < e.end + e.transfer &&
          item.end + item.transfer > e.start - e.transfer,
      ),
      "Activity overlaps another event or travel buffer.",
      "failed-precondition",
    );
  } else if (section === "packing") {
    check(typeof item.done === "boolean", "Completion must be boolean.");
    assignee(item.assignee);
    const norm = (x) => x.trim().toLowerCase().replace(/\s+/g, " ");
    check(
      !entries.some(
        (e) => e.id !== item.id && norm(e.name) === norm(item.name),
      ),
      "Packing item already exists.",
      "already-exists",
    );
  } else
    for (const list of [item.tasks, item.snapshot]) {
      check(
        Array.isArray(list) && list.length <= 25,
        "A checklist supports up to 25 tasks.",
      );
      const ids = new Set();
      for (const task of list) {
        fields(task, ["id", "name", "done", "assignee"]);
        id(task.id);
        text(task.name);
        check(!ids.has(task.id), "Duplicate task ID.");
        ids.add(task.id);
        check(typeof task.done === "boolean", "Completion must be boolean.");
        assignee(task.assignee);
      }
    }
}
function edit(t, e, uid) {
  role(t, uid, ["owner", "editor"]);
  fields(e, ["section", "before", "after", "opId"]);
  id(e.opId);
  const n = structuredClone(t);
  n.version++;
  const conflict = (ok) =>
    check(
      ok,
      "This item changed on another device. Refresh and review its latest values.",
      "aborted",
    );
  if (e.section === "budget") {
    conflict(e.before === t.budget || e.after === t.budget);
    n.budget = integer(e.after, 0, 100000000);
    return n;
  }
  if (e.section === "order") {
    const a = e.before,
      b = e.after;
    check(
      Array.isArray(a) &&
        Array.isArray(b) &&
        a.length === b.length &&
        new Set(a).size === a.length &&
        new Set(b).size === b.length &&
        b.every((x) => a.includes(x)),
      "Invalid order.",
    );
    const selected = t.itinerary.filter((x) => a.includes(x.id));
    conflict(
      same(
        selected.map((x) => x.id),
        a,
      ),
    );
    check(
      selected.every((x) => !x.locked) &&
        new Set(selected.map((x) => x.day)).size <= 1,
      "Only flexible same-day items may move.",
    );
    let i = 0;
    n.itinerary = t.itinerary.map((x) => {
      if (!a.includes(x.id)) return x;
      const key = b[i++];
      return selected.find((y) => y.id === key);
    });
    return n;
  }
  check(
    ["itinerary", "packing", "checklists"].includes(e.section),
    "Unknown edit section.",
  );
  for (const x of [e.before, e.after])
    check(
      x === null || (x && typeof x === "object" && !Array.isArray(x)),
      "Invalid item.",
    );
  check(e.before !== null || e.after !== null, "Empty edit.");
  const key = id(e.after?.id ?? e.before?.id),
    list = n[e.section],
    index = list.findIndex((x) => x.id === key),
    latest = index < 0 ? null : list[index];
  check(!e.before || e.before.id === key, "Cannot change item ID.");
  check(
    !latest?.locked && !e.after?.locked,
    "Race sessions are locked.",
    "failed-precondition",
  );
  if (e.after === null) {
    conflict(latest === null || same(latest, e.before));
    if (index >= 0) list.splice(index, 1);
  } else {
    conflict(!e.before || latest !== null);
    conflict(e.before !== null || latest === null || same(latest, e.after));
    check(
      latest !== null || list.length < 75,
      "This list has reached its item limit.",
      "resource-exhausted",
    );
    const merged = { ...latest, ...e.after };
    if (e.before && latest)
      for (const field of Object.keys(e.after)) {
        if (same(e.before[field], e.after[field]))
          merged[field] = latest[field];
        else
          conflict(
            same(latest[field], e.before[field]) ||
              same(latest[field], e.after[field]),
          );
      }
    validateItem(n, e.section, merged, list);
    if (index < 0) list.push(merged);
    else list[index] = merged;
  }
  check(
    Buffer.byteLength(JSON.stringify(n)) < 700000,
    "Trip is too large.",
    "resource-exhausted",
  );
  return n;
}
module.exports = { create, edit, role, id, text, check, fields };
