# Jani recording script — target 7 minutes 20 seconds

This is a rehearsal script, not evidence that a recording or Android demo has happened. Joint video target: 20–25 minutes. Reserve 7:20 for Jani; Rohan uses the remaining time for Android UX, ranking evaluation, his code modification, required answers, and shared introduction/conclusion. Deadline: December 13, 2026, 11:59 p.m. **Course-clock timezone still needs LMS confirmation.**

## Requirements confirmed by Jani from the course brief

One joint 20–25 minute video must show a clean-built working app, all eight required Firebase services and Featured AI Logic. Each presenter explains and modifies a personally owned behavior, supported by attributable commits and reproducible tests. Submit the working app, slides and tested APK in or linked from GitHub, plus an accessible video URL.

There are **two required undergraduate TropicaGuide topic questions for the team**, plus **at least one personally owned lifecycle question per presenter**. These are separate requirements. Exact topic prompts, lifecycle prompt selection, full Demo Guidelines and course-clock timezone remain pending LMS text. Do not invent wording or infer the timezone. Proposal summary: `docs/proposal.md`.

## Before recording

1. Rohan builds the connected debug app from the agreed source SHA with [Firebase setup](../firebase/setup.md). Verify two Android emulators can reach the same Firebase emulators. Record exact APK SHA-256 and source commit. Do not use the offline APK to claim Firebase functionality.
2. Run `npm test --prefix functions` and the emulator integration suite. Save terminal output. Start a fresh emulator session and run the seed. Open `.emulator-data/demo-access.json` privately. Owner account is `owner@circuitside.example`; second account is `editor@circuitside.example`; third permission-check account is `viewer@circuitside.example`. Never record passwords.
3. Stage windows: device A and B side by side; editor at `functions/index.js`, `functions/domain.js`, `functions/invite-policy.js`; test terminal; Firestore Emulator UI; GitHub Issue #1 and the actual PR/commit pages once published. Do not show a placeholder URL as a real PR or commit.
4. For a fresh on-screen create demonstration, use the owner account to create **Recording weekend** with Montréal, America/Toronto, CAD 300, Dec 12–13, sample race sessions. The seeded **Montréal shared weekend** is a separate rehearsal backup.

## Timed screens and narration

| Time | Exact screen/action | Suggested narration |
| --- | --- | --- |
| 0:00–0:35 | GitHub Issue #1 contract comment; then actual Jani PR and first full-SHA commit page, checking profile link | “My scope is Firebase persistence, authorization, invitations, and collaborative mutations. This is the contract Rohan's Flutter repository calls. These links show my attributable changes and the tests. Codex assisted implementation; I reviewed and verified the parts I demonstrate.” Only say the last sentence after personally reviewing and running the checks. |
| 0:35–1:15 | Device A: **Sign in** as owner, **New trip** → **New race weekend**, enter recording details, **Create trip** | “This build uses Firebase emulators. Auth identifies the owner; creation goes through a callable function and produces a member-readable trip.” Keep mode label visible. |
| 1:15–2:00 | A: open trip → **Trip** → **Travelers** → **Invite editor** → **Copy code**. B: sign in as editor → **Join**, paste code, open trip | “The server checks that I am the owner before issuing a random, expiring, single-use editor invitation. Joining updates membership and consumes the invite in one transaction.” |
| 2:00–2:50 | B: **Plan**, add a Food activity **Cafe**, Dec 12, 10:00–11:00, cost 12, no transfer; A: keep **Plan** open. Edit its name on B and watch A. Force-stop/relaunch B and sign in again if needed | “Both clients subscribe to the same trip. This update persists on the server. Relaunch reads it again; it is not local demo storage.” Only claim the observed result. |
| 2:50–3:35 | A: editor member's **Change trip access** → **Make viewer**. B: observe read-only UI. Terminal: show permission-denied integration assertion. Show expired/reused invite test output | “The UI hides editing, but the server also denies a direct viewer request. The tests bypass the UI to prove that. Expired and used codes cannot grant membership.” The separate viewer account can join using an **Invite viewer** code in rehearsal. |
| 3:35–4:35 | Editor: `functions/index.js` callable wrapper → `editTrip`; `functions/domain.js` role, merge and validation; emulator UI `trips/...`, nested itinerary and operations | “Auth verifies the token. Current membership authorizes the role inside the transaction. Validation checks fields, trip dates, locked sessions and overlap. Independent fields merge; conflicting changes return aborted. The aggregate, nested record and operation receipt commit together. A retry with the same operation ID and body does not apply twice.” |
| 4:35–5:15 | Terminal integration results for concurrent edits, lost-response replay, packing duplicates, checklist reset/restore; app **Lists** shows persisted lists if prepared | “Packing names normalize case and whitespace. Checklists keep a snapshot for reset and restore. Checklist task arrays are atomic: concurrent changes can require refresh. The receipt protects transport retries; pending operations are not yet persisted by Flutter across restart.” |
| 5:15–6:10 | Live change: `functions/invite-policy.js` and `functions/test/invite-policy.test.js`; run command below | “For a short workshop demo I am changing new invites from 24 hours to five minutes. Existing invites keep their stored expiry. The exact-expiry test still proves that equality is expired.” Explain the changed assertion, run tests, then restore 24 hours after recording unless the team adopts the change. |
| 6:10–6:50 | Show lifecycle-answer slide with exact LMS prompt after retrieved; discuss answer below as a rehearsal draft | “I own the lifecycle explanation for how authentication and snapshot listeners reconnect after app lifecycle changes.” Do not call this the required LMS answer until its exact wording is confirmed. |
| 6:50–7:20 | `docs/evidence/jani.md` and service matrix; hand back to Rohan | “Auth, Firestore, Functions and Storage have emulator checks. We still need recorded live verification of FCM, Remote Config, Analytics and Crashlytics and the exact submitted APK. Discovery is a labeled sample fallback. Rohan will demonstrate the Flutter experience and recommendation evaluation.” Update this statement only when new evidence exists. |

## Precise owned live modification

File: `functions/invite-policy.js`. Change:

```js
const INVITE_TTL_MS = 24 * 60 * 60 * 1000;
```

to:

```js
const INVITE_TTL_MS = 5 * 60 * 1000;
```

In `functions/test/invite-policy.test.js`, rename the first test to “new invitation expires in five minutes” and change its expected sum from `1000 + 24 * 60 * 60 * 1000` to `1000 + 5 * 60 * 1000`. Leave the used-invite and exact-expiry boundary assertions unchanged.

Run `node --test functions/test/invite-policy.test.js`, then `npm test --prefix functions`. Both must pass. Explain that storing absolute expiry makes old invitations unaffected. Restore both edits afterward unless the reviewed contract is intentionally changed. No live deployment is required for this demonstration.

## LMS material still required

Jani has the brief and proposal and supplied the confirmed requirements above. Await the **two exact REQUIRED IN PRESENTATION undergraduate TropicaGuide topic questions**, the **lifecycle question list**, the **full Demo Guidelines**, and the **course-clock timezone** from LMS. The repo proposal and rubric index do not contain those exact questions. Do not substitute guessed questions.

Provisional ownership: Jani takes the lifecycle question closest to authentication/listener persistence and one required topic question concerning collaboration or Firebase, if those exist. Rohan takes his own lifecycle question and the other exact topic question. Copy the actual wording into slides and this script before final recording; confirm ownership together.

Rehearsal answer, not an LMS quotation: `CircuitRepository.open` chooses Firebase or offline mode. Firebase Auth's state stream drives `_onUser`, which cancels prior trip/profile subscriptions and attaches listeners for the current UID. Trip snapshots include cache metadata; returning online catches missed server updates. `dispose` cancels listeners. Server authorization still runs for every callable; an old screen does not preserve an editor's permission after revocation. The automated fresh-client/reconnect check establishes backend durability; force-stop/relaunch of the exact APK still needs device evidence.
