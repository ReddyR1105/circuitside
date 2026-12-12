"use strict";
// Synthetic, local-only demo. Never seed a live project.
const { initializeApp } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");
const { getFirestore } = require("firebase-admin/firestore");
const { randomBytes } = require("node:crypto");
const { writeFileSync, mkdirSync } = require("node:fs");
const offset = Number(process.env.CIRCUITSIDE_TEST_PORT_OFFSET || "0");
const authHost = `127.0.0.1:${9099 + offset}`;
const firestoreHost = `127.0.0.1:${8080 + offset}`;
if (
  !Number.isInteger(offset) || offset < 0 || offset > 50000 ||
  process.env.GCLOUD_PROJECT !== "demo-circuitside" ||
  process.env.FIREBASE_AUTH_EMULATOR_HOST !== authHost ||
  process.env.FIRESTORE_EMULATOR_HOST !== firestoreHost
)
  throw Error("Seed requires explicit local demo emulator environment.");
initializeApp({ projectId: "demo-circuitside" });
(async () => {
  const auth = getAuth(),
    accounts = [];
  for (const role of ["owner", "editor", "viewer"]) {
    const uid = "demo-" + role,
      email = `${role}@circuitside.example`,
      password = randomBytes(12).toString("base64url");
    try {
      await auth.getUser(uid);
      await auth.updateUser(uid, { password });
    } catch (e) {
      if (e.code !== "auth/user-not-found") throw e;
      await auth.createUser({
        uid,
        email,
        password,
        displayName: `Demo ${role}`,
      });
    }
    await getFirestore()
      .doc(`users/${uid}`)
      .set({ name: `Demo ${role}`, tastes: ["Motorsport"], templates: [] });
    accounts.push({ role, email, password });
  }
  const owner = accounts[0];
  const login = await fetch(
    `http://${authHost}/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=demo-key`,
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ ...owner, returnSecureToken: true }),
    },
  );
  const { idToken } = await login.json();
  if (!idToken) throw Error("Demo login failed.");
  async function call(name, data) {
    const r = await fetch(
      `http://127.0.0.1:${5001 + offset}/demo-circuitside/us-central1/${name}`,
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${idToken}`,
        },
        body: JSON.stringify({ data }),
      },
    );
    const body = await r.json();
    if (body.error) throw Error(JSON.stringify(body.error));
    return body.result;
  }
  const id = "demo-montreal";
  await call("createTrip", {
    id,
    draft: {
      name: "Montréal shared weekend",
      city: "Montréal",
      zone: "America/Toronto",
      currency: "CAD",
      start: "2026-12-12",
      end: "2026-12-13",
      budget: 30000,
      seedRace: true,
    },
  });
  const invites = {
    editor: await call("makeInvite", { id, role: "editor" }),
    viewer: await call("makeInvite", { id, role: "viewer" }),
  };
  mkdirSync("../.emulator-data", { recursive: true });
  writeFileSync(
    "../.emulator-data/demo-access.json",
    JSON.stringify({ tripId: id, accounts, invites }, null, 2),
    { mode: 0o600 },
  );
  console.log(
    "Seeded demo-montreal. Local account passwords and one-use codes: .emulator-data/demo-access.json (ignored; do not publish).",
  );
})().catch((e) => {
  console.error(e);
  process.exitCode = 1;
});
