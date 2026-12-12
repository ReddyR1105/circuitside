const { test } = require("node:test");
const assert = require("node:assert/strict");
const { initializeApp, deleteApp } = require("firebase/app");
const {
  getAuth,
  connectAuthEmulator,
  createUserWithEmailAndPassword,
  signInWithEmailAndPassword,
  sendPasswordResetEmail,
  confirmPasswordReset,
} = require("firebase/auth");
const {
  getFirestore,
  connectFirestoreEmulator,
  doc,
  getDoc,
  setDoc,
  collection,
  query,
  where,
  getDocs,
  onSnapshot,
  disableNetwork,
  enableNetwork,
} = require("firebase/firestore");
const {
  getFunctions,
  connectFunctionsEmulator,
  httpsCallable,
} = require("firebase/functions");
const {
  getStorage,
  connectStorageEmulator,
  ref,
  uploadString,
  getBytes,
} = require("firebase/storage");
const { initializeApp: adminApp } = require("firebase-admin/app");
const { getFirestore: adminDb } = require("firebase-admin/firestore");
const { createHash, randomUUID } = require("node:crypto");
const portOffset = Number(process.env.CIRCUITSIDE_TEST_PORT_OFFSET || "0");
process.env.FIRESTORE_EMULATOR_HOST = `127.0.0.1:${8080 + portOffset}`;
const projectId = "demo-circuitside";
const admin = adminDb(adminApp({ projectId }, "tests"));
const apps = [];
function client(name) {
  const app = initializeApp(
    {
      projectId,
      apiKey: "demo-key",
      storageBucket: `${projectId}.appspot.com`,
    },
    name + randomUUID(),
  );
  apps.push(app);
  const auth = getAuth(app);
  connectAuthEmulator(auth, `http://127.0.0.1:${9099 + portOffset}`, { disableWarnings: true });
  const db = getFirestore(app);
  connectFirestoreEmulator(db, "127.0.0.1", 8080 + portOffset);
  const fn = getFunctions(app);
  connectFunctionsEmulator(fn, "127.0.0.1", 5001 + portOffset);
  const storage = getStorage(app);
  connectStorageEmulator(storage, "127.0.0.1", 9199 + portOffset);
  return {
    auth,
    db,
    storage,
    call: async (n, d) => (await httpsCallable(fn, n)(d)).data,
  };
}
const draft = {
  name: "Montréal shared weekend",
  city: "Montréal",
  zone: "America/Toronto",
  currency: "CAD",
  start: "2026-12-12",
  end: "2026-12-13",
  budget: 30000,
  seedRace: true,
};
const item = {
  id: "cafe",
  name: "Cafe",
  day: "2026-12-12",
  start: 600,
  end: 660,
  category: "Food",
  cost: 1200,
  transfer: 0,
  locked: false,
};
const edit = (section, before, after, opId = randomUUID()) => ({
  section,
  before,
  after,
  opId,
});
const rejects = (promise, code) =>
  assert.rejects(promise, (e) => e.code === code);
function seen(db, id, predicate, ...path) {
  return new Promise((resolve, reject) => {
    const timeout = setTimeout(() => {
      unsubscribe();
      reject(Error("snapshot timed out"));
    }, 15000);
    const unsubscribe = onSnapshot(
      doc(db, "trips", id, ...path),
      (s) => {
        if (s.exists() && predicate(s.data())) {
          clearTimeout(timeout);
          unsubscribe();
          resolve(s.data());
        }
      },
      (e) => {
        clearTimeout(timeout);
        reject(e);
      },
    );
  });
}
test(
  "authenticated shared flow, rules, persistence, concurrency and recovery",
  { timeout: 120000 },
  async (t) => {
    const owner = client("owner"),
      editor = client("editor"),
      viewer = client("viewer"),
      outsider = client("outsider");
    const suffix = randomUUID(),
      password = "Emulator-only-123!";
    const email = (name) => `${name}-${suffix}@example.test`;
    try {
      for (const [name, c] of Object.entries({
        owner,
        editor,
        viewer,
        outsider,
      }))
        await createUserWithEmailAndPassword(c.auth, email(name), password);
      const id = "trip-" + suffix;
      await t.test("password reset changes credentials in the Auth emulator", async () => {
        const reset = client("reset");
        const resetEmail = email("reset");
        const updatedPassword = "Updated-emulator-only-123!";
        await createUserWithEmailAndPassword(reset.auth, resetEmail, password);
        await sendPasswordResetEmail(reset.auth, resetEmail);
        const response = await fetch(
          `http://127.0.0.1:${9099 + portOffset}/emulator/v1/projects/${projectId}/oobCodes`,
        );
        assert.equal(response.ok, true);
        const { oobCodes } = await response.json();
        const code = oobCodes.find((entry) => entry.email === resetEmail && entry.requestType === "PASSWORD_RESET");
        assert.ok(code?.oobCode);
        await confirmPasswordReset(reset.auth, code.oobCode, updatedPassword);
        await signInWithEmailAndPassword(reset.auth, resetEmail, updatedPassword);
        assert.equal(reset.auth.currentUser.email, resetEmail);
      });
      await t.test(
        "unauthenticated and malformed invitations fail",
        async () => {
          const guest = client("guest");
          await rejects(
            guest.call("createTrip", { id: "guest-trip", draft }),
            "functions/unauthenticated",
          );
          await rejects(
            editor.call("joinTrip", { code: "INVALID" }),
            "functions/invalid-argument",
          );
          await rejects(
            editor.call("joinTrip", { code: "000000000000000000000000" }),
            "functions/not-found",
          );
        },
      );
      await t.test("create and stable create retry", async () => {
        const a = await owner.call("createTrip", { id, draft }),
          b = await owner.call("createTrip", { id, draft });
        assert.equal(a.trip.version, b.trip.version);
        await rejects(
          outsider.call("createTrip", { id, draft }),
          "functions/already-exists",
        );
        await seen(owner.db, id, (data) => data.createdAt != null, "system", "creation");
        await rejects(
          getDoc(doc(outsider.db, "trips", id, "system", "creation")),
          "permission-denied",
        );
      });
      await t.test(
        "editor invite joins; reuse and expired invites fail",
        async () => {
          const { code } = await owner.call("makeInvite", {
            id,
            role: "editor",
          });
          await editor.call("joinTrip", { code });
          await rejects(
            outsider.call("joinTrip", { code }),
            "functions/failed-precondition",
          );
          const expired = await owner.call("makeInvite", {
            id,
            role: "viewer",
          });
          await admin
            .doc(
              "invites/" +
                createHash("sha256").update(expired.code).digest("hex"),
            )
            .update({ expiresAt: Date.now() - 1 });
          await rejects(
            viewer.call("joinTrip", { code: expired.code }),
            "functions/failed-precondition",
          );
          const v = await owner.call("makeInvite", { id, role: "viewer" });
          await viewer.call("joinTrip", { code: v.code });
          await rejects(
            editor.call("makeInvite", { id, role: "editor" }),
            "functions/permission-denied",
          );
        },
      );
      await t.test(
        "editor write reaches both live listeners and nested records",
        async () => {
          const a = seen(owner.db, id, (x) =>
              x.itinerary.some((i) => i.id === item.id),
            ),
            b = seen(editor.db, id, (x) =>
              x.itinerary.some((i) => i.id === item.id),
            );
          await editor.call("editTrip", {
            id,
            edit: edit("itinerary", null, item),
          });
          await Promise.all([a, b]);
          assert.equal(
            (
              await getDoc(doc(editor.db, "trips", id, "itinerary", item.id))
            ).data().name,
            "Cafe",
          );
          assert.equal(
            (
              await getDocs(
                query(
                  collection(editor.db, "trips"),
                  where(
                    "memberIds",
                    "array-contains",
                    editor.auth.currentUser.uid,
                  ),
                ),
              )
            ).size,
            1,
          );
        },
      );
      await t.test(
        "viewer and outsider denied; private profiles and server-only writes",
        async () => {
          await rejects(
            viewer.call("editTrip", {
              id,
              edit: edit("itinerary", item, { ...item, name: "Denied" }),
            }),
            "functions/permission-denied",
          );
          await rejects(
            getDoc(doc(outsider.db, "trips", id)),
            "permission-denied",
          );
          await rejects(
            setDoc(doc(owner.db, "trips", id), { budget: 0 }),
            "permission-denied",
          );
          const uid = owner.auth.currentUser.uid;
          await setDoc(doc(owner.db, "users", uid), {
            name: "Owner",
            tastes: ["Food"],
            templates: [],
          });
          await rejects(
            getDoc(doc(editor.db, "users", uid)),
            "permission-denied",
          );
          await rejects(
            setDoc(doc(owner.db, "users", uid), {
              name: "Owner",
              tastes: [],
              templates: Array(16).fill({ name: "x" }),
            }),
            "permission-denied",
          );
        },
      );
      await t.test(
        "independent concurrent fields merge; same field conflicts",
        async () => {
          await Promise.all([
            owner.call("editTrip", {
              id,
              edit: edit("itinerary", item, { ...item, name: "Cafe renamed" }),
            }),
            editor.call("editTrip", {
              id,
              edit: edit("itinerary", item, { ...item, cost: 1400 }),
            }),
          ]);
          const current = (await getDoc(doc(owner.db, "trips", id)))
            .data()
            .itinerary.find((x) => x.id === item.id);
          assert.equal(current.name, "Cafe renamed");
          assert.equal(current.cost, 1400);
          const results = await Promise.allSettled(
            ["A", "B"].map((name) =>
              editor.call("editTrip", {
                id,
                edit: edit("itinerary", current, { ...current, name }),
              }),
            ),
          );
          assert.equal(
            results.filter((x) => x.status === "fulfilled").length,
            1,
          );
          assert.equal(
            results.find((x) => x.status === "rejected").reason.code,
            "functions/aborted",
          );
        },
      );
      await t.test(
        "lost-response retry applies once; changed operation is rejected",
        async () => {
          const e = edit("packing", null, {
            id: "hat",
            name: "Race Hat",
            done: false,
            assignee: editor.auth.currentUser.uid,
          });
          const a = await editor.call("editTrip", { id, edit: e });
          const b = await editor.call("editTrip", { id, edit: e });
          assert.equal(a.trip.version, b.trip.version);
          assert.equal(b.replayed, true);
          await rejects(
            editor.call("editTrip", {
              id,
              edit: { ...e, after: { ...e.after, done: true } },
            }),
            "functions/already-exists",
          );
          await rejects(
            editor.call("editTrip", {
              id,
              edit: edit("packing", null, {
                ...e.after,
                id: "hat2",
                name: " race   HAT ",
              }),
            }),
            "functions/already-exists",
          );
        },
      );
      await t.test(
        "concurrent packing fields merge and repeated completion settles",
        async () => {
          const before = (await getDoc(doc(owner.db, "trips", id))).data()
            .packing[0];
          await Promise.all([
            owner.call("editTrip", {
              id,
              edit: edit("packing", before, { ...before, done: true }),
            }),
            editor.call("editTrip", {
              id,
              edit: edit("packing", before, { ...before, name: "Weekend hat" }),
            }),
          ]);
          await editor.call("editTrip", {
            id,
            edit: edit("packing", before, { ...before, done: true }),
          });
          const after = (await getDoc(doc(owner.db, "trips", id))).data()
            .packing[0];
          assert.equal(after.done, true);
          assert.equal(after.name, "Weekend hat");
        },
      );
      await t.test(
        "profile registration is bounded and private template copies stay independent",
        async () => {
          const uid = owner.auth.currentUser.uid,
            profile = doc(owner.db, "users", uid);
          const template = {
            name: "Reusable essentials",
            tasks: [
              { id: "passport", name: "Passport", done: false, assignee: "" },
            ],
          };
          await setDoc(profile, {
            name: "Owner",
            tastes: [],
            templates: [template],
            notificationToken: "fixture-installation-id",
          });
          await rejects(
            setDoc(profile, {
              name: "Owner",
              tastes: [],
              templates: [],
              notificationToken: 42,
            }),
            "permission-denied",
          );
          await rejects(
            setDoc(profile, {
              name: "Owner",
              tastes: [],
              templates: [],
              notificationToken: "x".repeat(2049),
            }),
            "permission-denied",
          );
          const copy = {
            id: "template-copy",
            name: template.name,
            tasks: template.tasks,
            snapshot: [],
          };
          await owner.call("editTrip", {
            id,
            edit: edit("checklists", null, copy),
          });
          await editor.call("editTrip", {
            id,
            edit: edit("checklists", copy, {
              ...copy,
              tasks: [{ ...copy.tasks[0], done: true }],
            }),
          });
          assert.deepEqual((await getDoc(profile)).data().templates, [
            template,
          ]);
          await rejects(
            getDoc(doc(editor.db, "users", uid)),
            "permission-denied",
          );
          await rejects(
            getDoc(
              doc(
                editor.db,
                "trips",
                id,
                "operations",
                "create",
                "deliveries",
                uid,
              ),
            ),
            "permission-denied",
          );
        },
      );
      await t.test(
        "checklist reset/restore persists nested tasks",
        async () => {
          const tasks = [
            {
              id: "ticket",
              name: "Ticket",
              done: true,
              assignee: editor.auth.currentUser.uid,
            },
          ];
          const list = {
            id: "race-list",
            name: "Race day",
            tasks,
            snapshot: [],
          };
          await editor.call("editTrip", {
            id,
            edit: edit("checklists", null, list),
          });
          const reset = {
            ...list,
            tasks: tasks.map((x) => ({ ...x, done: false })),
            snapshot: tasks,
          };
          await editor.call("editTrip", {
            id,
            edit: edit("checklists", list, reset),
          });
          const restored = { ...list };
          await editor.call("editTrip", {
            id,
            edit: edit("checklists", reset, restored),
          });
          assert.equal(
            (
              await getDoc(
                doc(
                  editor.db,
                  "trips",
                  id,
                  "checklists",
                  "race-list",
                  "tasks",
                  "ticket",
                ),
              )
            ).data().done,
            true,
          );
        },
      );
      await t.test(
        "fresh sign-in reads durable state and reconnect catches missed changes",
        async () => {
          const fresh = client("relaunch");
          await signInWithEmailAndPassword(
            fresh.auth,
            email("editor"),
            password,
          );
          assert.equal(
            (await getDoc(doc(fresh.db, "trips", id))).data().packing.length,
            1,
          );
          await disableNetwork(fresh.db);
          await owner.call("editTrip", {
            id,
            edit: edit("budget", 30000, 31000),
          });
          await enableNetwork(fresh.db);
          await seen(fresh.db, id, (x) => x.budget === 31000);
        },
      );
      await t.test(
        "storage editor upload/member read; viewer write and outsider read denied",
        async () => {
          const path = `trips/${id}/itinerary.json`;
          await uploadString(
            ref(editor.storage, path),
            JSON.stringify({ itinerary: [item] }),
            "raw",
            { contentType: "application/json" },
          );
          assert.ok((await getBytes(ref(viewer.storage, path))).byteLength > 0);
          await rejects(
            uploadString(ref(viewer.storage, path), "{}", "raw", {
              contentType: "application/json",
            }),
            "storage/unauthorized",
          );
          await rejects(
            getBytes(ref(outsider.storage, path)),
            "storage/unauthorized",
          );
        },
      );
      await t.test("trip photo upload and download respect membership and media type", async () => {
        const path = `trips/${id}/photo`;
        const png = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jEsoAAAAASUVORK5CYII=";
        const image = { contentType: "image/png" };
        await uploadString(ref(editor.storage, path), png, "base64", image);
        assert.deepEqual(
          Buffer.from(await getBytes(ref(viewer.storage, path))),
          Buffer.from(png, "base64"),
        );
        await rejects(
          uploadString(ref(viewer.storage, path), png, "base64", image),
          "storage/unauthorized",
        );
        await rejects(getBytes(ref(outsider.storage, path)), "storage/unauthorized");
        await rejects(
          uploadString(ref(editor.storage, path), "{}", "raw", { contentType: "application/json" }),
          "storage/unauthorized",
        );
      });
      await t.test(
        "two simultaneous joins consume an invite exactly once",
        async () => {
          const one = client("race-one"),
            two = client("race-two");
          await createUserWithEmailAndPassword(
            one.auth,
            email("race-one"),
            password,
          );
          await createUserWithEmailAndPassword(
            two.auth,
            email("race-two"),
            password,
          );
          const { code } = await owner.call("makeInvite", {
            id,
            role: "viewer",
          });
          const results = await Promise.allSettled([
            one.call("joinTrip", { code }),
            two.call("joinTrip", { code }),
          ]);
          assert.equal(
            results.filter((x) => x.status === "fulfilled").length,
            1,
          );
          assert.equal(
            results.find((x) => x.status === "rejected").reason.code,
            "functions/failed-precondition",
          );
        },
      );
      await t.test(
        "discovery explicitly returns fixture fallback",
        async () => {
          assert.equal(
            (
              await editor.call("discover", {
                id,
                query: "cafe",
                category: "Food",
              })
            ).reason,
            "provider-not-configured",
          );
        },
      );
      await t.test(
        "revocation denies old operation retry and clears assignments",
        async () => {
          await owner.call("changeMember", {
            id,
            member: editor.auth.currentUser.uid,
            role: null,
          });
          await rejects(
            editor.call("editTrip", { id, edit: edit("budget", 31000, 32000) }),
            "functions/permission-denied",
          );
          await rejects(
            getDoc(doc(editor.db, "trips", id)),
            "permission-denied",
          );
          assert.equal(
            (await getDoc(doc(owner.db, "trips", id))).data().packing[0]
              .assignee,
            "",
          );
        },
      );
    } finally {
      await Promise.all(apps.map(deleteApp));
    }
  },
);
