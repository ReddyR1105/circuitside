"use strict";
const { initializeApp } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");
const { onCall } = require("firebase-functions/v2/https");
const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { randomBytes, createHash } = require("node:crypto");
const { isDeepStrictEqual: same } = require("node:util");
const d = require("./domain");
initializeApp();
const db = getFirestore();
const invitePolicy = require("./invite-policy");
const hash = (x) => createHash("sha256").update(x).digest("hex");
const callable = (handler) =>
  onCall({ region: "us-central1", maxInstances: 10 }, (req) => {
    d.check(req.auth, "Sign in to continue.", "unauthenticated");
    return handler(req.data, req.auth);
  });
const tripRef = (id) => db.doc(`trips/${d.id(id)}`);
async function readTrip(tx, ref, uid, roles) {
  const snap = await tx.get(ref);
  d.check(snap.exists, "Trip unavailable.", "not-found");
  const trip = snap.data();
  d.role(trip, uid, roles);
  return trip;
}
// Aggregate snapshots and nested records commit atomically; clients cannot write either.
function save(tx, ref, next, previous) {
  tx.set(ref, next);
  for (const section of ["itinerary", "packing", "checklists"]) {
    const old = previous?.[section] ?? [];
    for (const item of next[section]) {
      const prior = old.find((x) => x.id === item.id);
      if (same(prior, item)) continue;
      const itemRef = ref.collection(section).doc(item.id);
      tx.set(itemRef, { ...item, version: next.version });
      if (section === "checklists") {
        for (const task of item.tasks)
          tx.set(itemRef.collection("tasks").doc(task.id), task);
        for (const task of prior?.tasks ?? [])
          if (!item.tasks.some((x) => x.id === task.id))
            tx.delete(itemRef.collection("tasks").doc(task.id));
      }
    }
    for (const item of old)
      if (!next[section].some((x) => x.id === item.id)) {
        const itemRef = ref.collection(section).doc(item.id);
        tx.delete(itemRef);
        if (section === "checklists")
          for (const task of item.tasks)
            tx.delete(itemRef.collection("tasks").doc(task.id));
      }
  }
  for (const [uid, member] of Object.entries(next.members))
    if (!same(previous?.members[uid], member))
      tx.set(ref.collection("members").doc(uid), member);
  for (const uid of previous?.memberIds ?? [])
    if (!next.memberIds.includes(uid))
      tx.delete(ref.collection("members").doc(uid));
  for (const day of new Set(
    [...next.itinerary, ...(previous?.itinerary ?? [])].map((x) => x.day),
  )) {
    const items = next.itinerary.filter((x) => x.day === day);
    if (
      !same(
        items,
        previous?.itinerary.filter((x) => x.day === day),
      )
    )
      tx.set(ref.collection("days").doc(day), {
        day,
        itemIds: items.map((x) => x.id),
        version: next.version,
      });
  }
}
exports.createTrip = callable(async (data, auth) => {
  d.fields(data, ["id", "draft"]);
  const ref = tripRef(data.id),
    proposed = d.create(data.draft, auth.uid, auth.token.name || "Traveler");
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref),
      receipt = await tx.get(ref.collection("operations").doc("create"));
    if (snap.exists) {
      d.check(
        receipt.exists &&
          receipt.data().uid === auth.uid &&
          same(receipt.data().draft, data.draft),
        "Trip ID already exists.",
        "already-exists",
      );
      return { trip: snap.data() };
    }
    save(tx, ref, proposed);
    tx.create(ref.collection("operations").doc("create"), {
      uid: auth.uid,
      draft: data.draft,
    });
    return { trip: proposed };
  });
});
exports.recordTripCreation = onDocumentCreated(
  { document: "trips/{tripId}", region: "us-central1", maxInstances: 3 },
  async (event) => {
    if (!event.data) return;
    await event.data.ref.collection("system").doc("creation").set({
      createdAt: event.data.createTime,
    });
  },
);
exports.editTrip = callable(async (data, auth) => {
  d.fields(data, ["id", "edit"]);
  d.fields(data.edit, ["section", "before", "after", "opId"]);
  d.id(data.edit.opId);
  const ref = tripRef(data.id),
    receipt = ref
      .collection("operations")
      .doc(hash(auth.uid + ":" + data.edit.opId));
  return db.runTransaction(async (tx) => {
    const trip = await readTrip(tx, ref, auth.uid, ["owner", "editor"]),
      old = await tx.get(receipt);
    if (old.exists) {
      d.check(
        same(old.data().edit, data.edit),
        "Operation ID reused with different content.",
        "already-exists",
      );
      return { trip, replayed: true };
    }
    const next = d.edit(trip, data.edit, auth.uid);
    save(tx, ref, next, trip);
    tx.create(receipt, {
      uid: auth.uid,
      edit: data.edit,
      version: next.version,
    });
    return { trip: next, replayed: false };
  });
});
exports.makeInvite = callable(async (data, auth) => {
  d.fields(data, ["id", "role"]);
  d.check(["editor", "viewer"].includes(data.role), "Invalid invite role.");
  const ref = tripRef(data.id),
    code = randomBytes(12).toString("hex").toUpperCase(),
    expiresAt = invitePolicy.expiresAt(Date.now());
  await db.runTransaction(async (tx) => {
    await readTrip(tx, ref, auth.uid, ["owner"]);
    tx.create(db.doc(`invites/${hash(code)}`), {
      tripId: ref.id,
      role: data.role,
      createdBy: auth.uid,
      expiresAt,
      usedBy: null,
    });
  });
  return { code, expiresAt };
});
exports.joinTrip = callable(async (data, auth) => {
  d.fields(data, ["code"]);
  d.check(
    typeof data.code === "string" && /^[A-F0-9]{24}$/.test(data.code),
    "Invalid invitation.",
  );
  return db.runTransaction(async (tx) => {
    const inviteRef = db.doc(`invites/${hash(data.code)}`),
      snap = await tx.get(inviteRef);
    d.check(snap.exists, "Invitation unavailable.", "not-found");
    const invite = snap.data();
    d.check(
      invitePolicy.usable(invite, Date.now()),
      "Invitation expired or already used.",
      "failed-precondition",
    );
    const ref = tripRef(invite.tripId),
      tripSnap = await tx.get(ref);
    d.check(tripSnap.exists, "Trip unavailable.", "not-found");
    const trip = tripSnap.data();
    d.check(
      trip.members[invite.createdBy]?.role === "owner",
      "Invitation issuer no longer authorized.",
      "permission-denied",
    );
    d.check(
      !Object.hasOwn(trip.members, auth.uid),
      "Already a trip member.",
      "already-exists",
    );
    d.check(
      trip.memberIds.length < 20,
      "Trip member limit reached.",
      "resource-exhausted",
    );
    const next = {
      ...trip,
      version: trip.version + 1,
      members: {
        ...trip.members,
        [auth.uid]: { name: auth.token.name || "Traveler", role: invite.role },
      },
      memberIds: [...trip.memberIds, auth.uid],
    };
    save(tx, ref, next, trip);
    tx.update(inviteRef, { usedBy: auth.uid });
    return { id: ref.id, trip: next };
  });
});
exports.changeMember = callable(async (data, auth) => {
  d.fields(data, ["id", "member", "role"]);
  d.text(data.member, 128);
  d.check(
    data.role === null || ["editor", "viewer"].includes(data.role),
    "Invalid role.",
  );
  const ref = tripRef(data.id);
  return db.runTransaction(async (tx) => {
    const trip = await readTrip(tx, ref, auth.uid, ["owner"]);
    d.check(
      trip.members[data.member] && trip.members[data.member].role !== "owner",
      "Cannot change owner or unknown member.",
      "failed-precondition",
    );
    const next = structuredClone(trip);
    next.version++;
    if (data.role === null) {
      delete next.members[data.member];
      next.memberIds = next.memberIds.filter((x) => x !== data.member);
      for (const item of next.packing)
        if (item.assignee === data.member) item.assignee = "";
      for (const list of next.checklists)
        for (const task of [...list.tasks, ...list.snapshot])
          if (task.assignee === data.member) task.assignee = "";
    } else next.members[data.member].role = data.role;
    save(tx, ref, next, trip);
    return { trip: next };
  });
});
exports.discover = callable(async (data, auth) => {
  d.fields(data, ["id", "query", "category"]);
  d.text(data.query, 120);
  d.check(
    ["All", "Motorsport", "Food", "Culture", "Outdoors", "Travel"].includes(
      data.category,
    ),
    "Invalid category.",
  );
  await db.runTransaction((tx) => readTrip(tx, tripRef(data.id), auth.uid));
  return {
    available: false,
    activities: [],
    source: "fixture",
    reason: "provider-not-configured",
  };
});

// Push is deliberately opt-in until the connected build and live project are ready.
// The client field notificationToken contains the FID returned by onRegistered.
const { defineBoolean } = require("firebase-functions/params");
const { getMessaging } = require("firebase-admin/messaging");
const { FieldValue } = require("firebase-admin/firestore");
const { notifyOperation } = require("./notifications");
const notificationsEnabled = defineBoolean("FCM_NOTIFICATIONS_ENABLED", {
  default: false,
});
exports.notifyTripEdit = onDocumentCreated(
  {
    document: "trips/{tripId}/operations/{operationId}",
    region: "us-central1",
    maxInstances: 3,
    retry: true,
  },
  async (event) => {
    const operation = event.data?.data();
    if (
      !operation?.edit ||
      process.env.FUNCTIONS_EMULATOR === "true" ||
      !notificationsEnabled.value()
    )
      return;
    const operationRef = event.data.ref;
    const result = await notifyOperation(
      {
        tripId: event.params.tripId,
        actorId: operation.uid,
        eventId: event.id,
      },
      {
        getTrip: async (id) => (await db.doc(`trips/${id}`).get()).data(),
        getRegistration: async (uid) =>
          (await db.doc(`users/${uid}`).get()).data()?.notificationToken,
        getState: async (uid) =>
          (await operationRef.collection("deliveries").doc(uid).get()).data(),
        saveState: (uid, state) =>
          operationRef.collection("deliveries").doc(uid).set(state),
        send: (message) => getMessaging().send(message),
        forgetRegistration: (uid, fid) =>
          db.runTransaction(async (tx) => {
            const ref = db.doc(`users/${uid}`),
              snap = await tx.get(ref);
            if (snap.data()?.notificationToken === fid)
              tx.update(ref, { notificationToken: FieldValue.delete() });
          }),
      },
    );
    if (result.failed)
      throw new Error(
        "Transient or configuration failure sending trip update; retry required.",
      );
  },
);
