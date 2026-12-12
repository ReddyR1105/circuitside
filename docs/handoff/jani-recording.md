# Jani recording script — target 7 minutes 20 seconds

This is a rehearsal script, not evidence that a recording or Android demo has happened. Joint video target: 20–25 minutes. Reserve 7:20 for Jani; Rohan uses the remaining time for Android UX, ranking evaluation, his code modification, required answers, and shared introduction/conclusion. Deadline: December 13, 2026, 11:59 p.m. **Course-clock timezone still needs LMS confirmation.**

## Requirements confirmed by Jani from the course brief

One joint 20–25 minute video must show a clean-built working app, all eight required Firebase services and Featured AI Logic. Each presenter explains and modifies a personally owned behavior, supported by attributable commits and reproducible tests. Submit the working app, slides and tested APK in or linked from GitHub, plus an accessible video URL.

There are **two required undergraduate TropicaGuide topic questions for the team**, plus **at least one personally owned lifecycle question per presenter**. These are separate requirements. Exact topic prompts, lifecycle prompt selection, any remaining LMS instructions and course-clock timezone remain pending LMS text. Do not invent wording or infer the timezone. Proposal summary: `docs/proposal.md`.

## Before recording

1. Rohan builds the connected debug app from the agreed source SHA with [Firebase setup](../firebase/setup.md). Verify two Android emulators can reach the same Firebase emulators. Record exact APK SHA-256 and source commit. Do not use the offline APK to claim Firebase functionality.
2. Run `npm test --prefix functions` and the emulator integration suite. Save terminal output. Start a fresh emulator session and run the seed. Open `.emulator-data/demo-access.json` privately. Owner account is `owner@circuitside.example`; second account is `editor@circuitside.example`; third permission-check account is `viewer@circuitside.example`. Never record passwords.
3. Stage windows: device A and B side by side; editor at `functions/index.js`, `functions/domain.js`, `functions/invite-policy.js`; test terminal; Firestore Emulator UI; GitHub Issue #1 and the actual PR/commit pages once published. Do not show a placeholder URL as a real PR or commit.
4. Use a fresh local session for invitation rehearsal. The current editor already joined Montréal. Keep unused codes off-screen and mask code entry. Preserve the current session until recording preparation.

## Joint running order for 22 minutes

| Team clock | Screens and assignments |
| --- | --- |
| 0–2 min | Both introduce CircuitSide, Het Jani and Rohan, race travelers, fixed race times, shared activities, budget and packing. Show the proposal and assignment slide. Add both exact undergraduate U IDs and prompts from LMS before recording. Het covers the core workflow and Rohan covers Featured AI Logic. List a separate lifecycle question per presenter. |
| 2–8 min | Show wireframes and UI → Auth → callable → transaction → listeners diagram. Each person introduces their lifecycle question before tracing their own work and changing one behavior. Het uses segments 0:00–2:35 below. Rohan shows his Flutter design, owned change and regression test. |
| 8–17 min | Show clean build, SHA, project and installed app. Het uses 2:35–5:20 for the core workflow. Rohan answers the second U prompt with recommendation inputs, ranking, fallback and comparison. Walk through [all eight services](../firebase/service-verification.md) with actual device and console evidence. Fill missing live checks before claiming completion. |
| 17–22 min | Show normal, boundary and failure tests. Het uses 5:20–7:20. Each presenter completes the lifecycle answer they introduced. Jointly state verified behavior, limitations and next work, then show submission links. |

## Het’s cumulative 7:20 across those sections

| Time | Screen and narration |
| --- | --- |
| 0:00–0:40 | Introduce the selected lifecycle question on the assignment slide. Open [Issue #1](https://github.com/ReddyR1105/circuitside/issues/1), [PR #10](https://github.com/ReddyR1105/circuitside/pull/10) and [my implementation](https://github.com/ReddyR1105/circuitside/commit/d94363fa14ed9b806bc32fad62d7d50af6ed8e0a). “I worked on invitations, access rules and shared edits with Codex assistance. Here’s what happens when someone checks a packing item.” |
| 0:40–1:35 | Show lib/repository.dart editTrip, functions/index.js editTrip and functions/domain.js. “The client sends a trip ID, before and after values and an operation ID. The callable verifies authentication. The transaction reads current membership and allows owners and editors. It checks for a retry and validates the change. The trip, nested data and operation receipt commit together. Both phones listen for snapshots.” |
| 1:35–2:35 | Perform the invite change below. “Five minutes shortens the window for using new invitations. Stored expirations stay unchanged. Equality at expiry is rejected.” Show the passing focused test and restore the rehearsal change. |
| 2:35–3:30 | Answer the exact core workflow prompt in context. Show emulator mode and owner’s Montréal trip → Travelers → Invite editor. Pause capture for the code. On the editor phone choose Join → Continue. Explain the single-use membership transaction. |
| 3:30–4:40 | Owner → Lists → Add packing item → Ear protection. Show Firestore packing document, editor checkbox, both counts, owner relaunch and reopened Lists. “One group member can see what’s already packed without asking everyone again.” |
| 4:40–5:20 | Show viewer controls and direct denial alongside the Functions log. “A disabled control helps the user, and the server independently checks permission.” Show the Storage emulator test and state its limits. |
| 5:20–6:10 | Show jani-tests/emulator.txt and unit.txt. Point to the successful edit, exact expiry, simultaneous joins, same-field conflict, retry and reconnect. Explain why a retry must reuse the original operation ID and payload. |
| 6:10–6:50 | Return to the exact lifecycle prompt and use the rehearsal answer below if applicable. Show the relaunch evidence. |
| 6:50–7:20 | Show rubric index and service matrix. “We demonstrated shared packing locally. Device notifications and cloud reports need separate evidence.” Update based on the actual final run. Hand back to Rohan for joint reflection. |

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

Jani has the brief and proposal and supplied the confirmed requirements above. Await the **two exact REQUIRED IN PRESENTATION undergraduate TropicaGuide topic questions**, the **lifecycle question list**, any remaining **Demo Guidelines**, and the **course-clock timezone** from LMS. The repo proposal and rubric index do not contain those exact questions. Do not substitute guessed questions.

Provisional ownership: Jani takes the lifecycle question closest to authentication/listener persistence and one required topic question concerning collaboration or Firebase, if those exist. Rohan takes his own lifecycle question and the other exact topic question. Copy the actual wording into slides and this script before final recording; confirm ownership together.

Rehearsal answer, not an LMS quotation: `CircuitRepository.open` chooses Firebase or offline mode. Firebase Auth's state stream drives `_onUser`, which cancels prior trip/profile subscriptions and attaches listeners for the current UID. Trip snapshots include cache metadata; returning online catches missed server updates. `dispose` cancels listeners. Server authorization still runs for every callable; an old screen does not preserve an editor's permission after revocation. The automated fresh-client/reconnect check establishes backend durability; the [installed emulator APK](../evidence/jani-demo-session.md) retained owner authentication and the checked item after force-stop and relaunch.
