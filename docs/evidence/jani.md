# Jani’s contribution evidence

**Latest checkpoint** — [Installed Android APK, source, hash, screenshots and retest](jani-demo-session.md). The owner/editor flow and viewer denial passed locally. Earlier SDK blockers below describe prior attempts. No cloud APK or paired sign-off yet.

Date: December 11, 2026. Work was performed with Codex on Jani's laptop. Human review, personal test execution and oral explanation remain to be recorded; automated checks below were run by Codex.

**Confirmed identity:** Het Jani, [`het1406`](https://github.com/het1406). Authenticated GitHub `/user` returns account ID 166822682; repo permissions confirm push access. Repository-local `git var GIT_AUTHOR_IDENT` now reports `Het Jani <166822682+het1406@users.noreply.github.com>`, using GitHub's ID-based noreply format for this 2024-created account. No private email is published.

**First real implementation commit:** [d94363fa14ed9b806bc32fad62d7d50af6ed8e0a](https://github.com/ReddyR1105/circuitside/commit/d94363fa14ed9b806bc32fad62d7d50af6ed8e0a). Pushed from this laptop using het1406's existing credential. Opened the public commit page and checked GitHub's commit API: author.login = het1406, author.html_url = https://github.com/het1406. Author attribution is verified; this is not a claim of cryptographic signing or human review.

Branch: [`jani/1-firebase-contract`](https://github.com/ReddyR1105/circuitside/tree/jani/1-firebase-contract), based on main `35a5849e41c046e51df57070dc313e6981746e02`. Existing local changes were inspected and preserved before publication. The implementation commit contains backend code, tests, Firebase rules/configuration, Android FID metadata and AI disclosure. Documentation/evidence is published separately. PR: [#10](https://github.com/ReddyR1105/circuitside/pull/10), opened as het1406. GitHub confirms ReddyR1105 is a requested reviewer; review completion remains pending.

Coordination: [contract](https://github.com/ReddyR1105/circuitside/issues/1#issuecomment-7629793613), [full handoff](https://github.com/ReddyR1105/circuitside/issues/1#issuecomment-7629981584), [FCM follow-up](https://github.com/ReddyR1105/circuitside/issues/7#issuecomment-7631892349).

## Implemented and published

| Issues | Outcome | Evidence | Review status |
| --- | --- | --- | --- |
| #1 | Client-compatible contract, emulator configuration, reproducible private demo seed | [Contract](../firebase/contract.md), [setup](../firebase/setup.md), `functions/seed.js`; seed ran successfully | Contract sent to Rohan in Issue #1; response pending |
| #2 | Authenticated callables, private profile rules, owner-issued expiring single-use invites, role changes and revocation | `functions/index.js`, `functions/invite-policy.js`, `firestore.rules` | Emulator verified; human review/Android pending |
| #3–#4 | Transactional aggregate/nested trip records, snapshots, field conflict resolution, operation receipts and replay checks | `functions/domain.js`, integration tests below | Emulator verified; Android pending |
| #5 | Packing normalization/assignment, checklist reset/restore persistence, explicit sample discovery fallback | Domain and integration tests below | No live discovery/travel provider implemented |
| #7 | Auth, Firestore, Functions, Storage emulator checks | [Emulator output](jani-tests/emulator.txt) | Four remaining services require live verification; FCM sender implemented with fixture tests; live delivery pending |
| #8 | Setup, handoff, timed recording script and rubric gap audit | [Script](../handoff/jani-recording.md), [handoff](../handoff/jani-to-rohan.md) | Actual pairing, APK, slides, recording and LMS answers pending |

## Executed checks

Environment: Node 24.14.1, Firebase CLI 15.36.0, Java 25.0.4.1, demo project `demo-circuitside`; dependency versions locked in `functions/package-lock.json`. No Flutter executable was found on PATH, so no Flutter analyzer/test, Android installation or physical-device claim is made.

Commands actually run from repo root:

```sh
npm test --prefix functions
firebase emulators:start --project demo-circuitside --only auth,firestore,functions,storage
# In a second terminal, against those running emulators:
npm run test:integration --prefix functions
npm audit --prefix functions
node --check functions/index.js
node --check functions/domain.js
node --check functions/seed.js
git diff --check
```

Results: **13/13 unit/fixture tests passed** ([output](jani-tests/unit.txt)); **16/16 reported emulator tests passed**, comprising 15 workflow subtests plus their parent ([output](jani-tests/emulator.txt)). Dependency audit after update: **0 vulnerabilities**. Syntax and whitespace checks passed. Expected `PERMISSION_DENIED` logs come from assertions testing forbidden writes. Initial unit testing found an indexing bug in reorder; it was fixed before the passing recorded run. Emulator Storage emitted Java deprecation warnings but its actual access tests passed.

| Workflow / environment | Exact reproduction in automated suite | Expected | Actual |
| --- | --- | --- | --- |
| Auth / emulator | Create four synthetic accounts with email/password; invoke createTrip from unsigned client | Auth users succeed; unsigned call returns unauthenticated | Pass |
| Trip create / emulator | Owner calls same id/draft twice; outsider reuses ID | Same version for creator retry; outsider already-exists | Pass |
| Invitations / emulator | Owner issues editor code; editor joins; outsider reuses; admin test fixture expires another code; viewer attempts it | Valid join; used/expired codes failed-precondition; malformed/unknown code rejected | Pass |
| Invite concurrency / emulator | Two new accounts simultaneously join with one code | Exactly one succeeds | Pass |
| Sync / emulator | Two independent client listeners wait; editor inserts Cafe event; read nested item and membership query | Both listeners observe same mutation and nested document exists | Pass |
| Authorization / emulator | Viewer sends edit directly; outsider reads trip; owner attempts direct trip write; editor reads owner's profile; owner exceeds template count | Every forbidden operation denied | Pass |
| Concurrent edits / emulator | Owner renames and editor changes cost from same prior item; then two clients change same name differently | Independent fields merge; one incompatible edit aborts | Pass |
| Retry / emulator | Resend identical packing edit/opId, then reuse ID with different body | No second version increment; modified body already-exists | Pass; simulated lost response, not packet-loss injection |
| Packing / emulator + unit | Insert assigned Race Hat, insert whitespace/case variant; unknown assignee and 76th item | Duplicate/invalid/limit rejection | Pass |
| Checklists / emulator + unit | Insert tasks, save reset snapshot, restore; read nested task; check 25/26-task boundaries and copy isolation | Restored completion; 25 accepted/26 denied; input unchanged | Pass |
| Relaunch/reconnect / emulator SDK | Fresh app instance signs in; read saved packing; disable Firestore network, owner changes budget, enable network and observe | Durable data and catch-up snapshot | Pass; not Android force-stop/relaunch |
| Storage / emulator | Editor uploads JSON, viewer reads, viewer upload and outsider download fail | Membership/role access enforced | Pass |
| Discovery / emulator + fixture | Call discover for Food/cafe | available=false, provider-not-configured; Flutter chooses labeled sample catalog | Pass for callable result; Flutter screen not run here |
| Revocation / emulator | Owner removes editor; old client attempts edit/read; inspect assignment | Permission denied and assignment cleared | Pass |
| Boundary validation / unit | Date/duration/timezone/money bounds; overlap/adjacency/locked events; reorder; exact invite expiry | Stable invalid/conflict results; expiry equality denied | Pass |

## Service acceptance and remaining decisions

| Service | Verified here | Still required |
| --- | --- | --- |
| Authentication | Emulator registration, sign-in, unsigned call denial | Live sign-in/password reset and Android session persistence |
| Firestore | Emulator rules, nested transactions, listeners, conflicts, reconnect | Production rules and two-device Android demonstration |
| Cloud Functions | Six real callable handlers in emulator | Intended project/IAM/billing decision and deployed-call verification |
| Storage | Emulator upload/read/denials | Production bucket/cross-service permission and APK snapshot flow |
| FCM | Five sender fixture tests; guarded trigger invocation in emulator | Native APK registration, live delivery, denied permission and token refresh/logout handling |
| Remote Config | Existing client adapter inspected only | Live defaults/fetch/activate/outage observations |
| Analytics | Existing client adapter inspected only | DebugView event arrival and opt-out/failed-network behavior |
| Crashlytics | Existing client adapter inspected only | Native setup, intentional development crash, relaunch and report arrival |

No matching CircuitSide project was identifiable in the signed-in Firebase account. No live deployment or billing changes were made. No Places/Routes credentials or adapter were configured; discovery/travel freshness and provider failures are not verified. Checklist arrays use explicit conflicts instead of per-task merging. Flutter does not yet persist pending operation payloads across restart. Invite creation is not idempotent; repeated requests can issue separate codes. Large bulk membership changes remain subject to Firestore transaction limits and need scale testing; current evidence is a small capstone demo.

Verified attribution is now complete; the team must supply Firebase project/access, full course brief, two exact topic questions, lifecycle choices and course-clock timezone. Rohan must review and pair on the exact connected APK. [Rubric index](rubric-index.md) keeps those claims open.

## Follow-up after brief clarification

Jani confirmed the clean-build/all-eight-services/Featured-AI demonstration, one joint 20–25 minute video, and repository-linked app/slides/tested APK plus accessible video URL. The **two team topic questions** and **one personally owned lifecycle answer per presenter** are separate requirements. Exact LMS wording, full Demo Guidelines and timezone remain pending; no prompt wording has been invented. Proposal summary remains `docs/proposal.md`.

Implemented `functions/notifications.js` and the opt-in `notifyTripEdit` trigger. Five **fixture** tests cover registered-peer selection using FIDs, completed-event replay, transient retry, expired-versus-refreshed registration cleanup, and revocation/malformed/missing state. No FCM network send occurred. Added Android installation-ID manifest metadata; XML parsing passed, Android build still unavailable. Emulator evidence now includes concurrent packing completion/name merge, private template-copy isolation, malformed/oversized registration denial and server-only delivery record denial. New totals: 13 unit/fixture tests and 16 emulator tests (15 workflow subtests plus parent), all passed. See [service verification plan](../firebase/service-verification.md) for exact live checks and limitations.

Published [Issue #7 update to Rohan](https://github.com/ReddyR1105/circuitside/issues/7#issuecomment-7631892349) with the notification implementation, actual test totals, Android handoff and clarified presentation requirements.

## Publication rerun and Android attempt

On the publication run, the existing Auth/Firestore/Functions/Storage emulators were confirmed running, the synthetic Montréal seed completed again, and 13 unit/fixture plus 16 reported emulator tests passed. Saved output is refreshed above. Two Android AVDs (Pixel_4a and Campus_Class) booted successfully as emulator-5554 and emulator-5556; both returned sys.boot_completed=1. No connected CircuitSide screen was shown: `flutter pub get` failed because local Dart 3.9.2 is below required ^3.13.3. [Actual failure output](jani-tests/flutter-build-blocker.txt). The earlier PATH-only inspection missed the installed SDK; this deeper inspection found it outside PATH, but it is incompatible. Available disk after both devices booted and npm cache cleanup was about 888 MiB, blocking a safe fresh SDK/build installation here.

[90-second script and exact build/install commands](../handoff/jani-short-demo.md) distinguish the desired two-device walkthrough from actual emulator-SDK evidence. No APK filename is presented as an existing tested artifact. All-eight-service status remains in [service verification](../firebase/service-verification.md).

## Published links and handoff confirmation

- [PR #10](https://github.com/ReddyR1105/circuitside/pull/10): open, author het1406; requested reviewer ReddyR1105 verified via GitHub API.
- [Backend implementation and tests](https://github.com/ReddyR1105/circuitside/commit/d94363fa14ed9b806bc32fad62d7d50af6ed8e0a): first author-linked commit.
- [Contract, evidence and recording handoff](https://github.com/ReddyR1105/circuitside/commit/8bc01e20181016c06ca5877e0a386db124223ba2).
- [Published handoff to Rohan](https://github.com/ReddyR1105/circuitside/issues/1#issuecomment-7638859293): branch/PR/commit links, results, exact build helper, APK/hash request and pairing checklist sent. No response or paired verification is claimed.

Refreshed Firebase project inspection still showed four accessible projects and no CircuitSide/TropicaGuide name match. Intended live project must be supplied/confirmed; no unrelated project was selected. Credentials, generated passwords/invites, emulator exports and native signing material remain excluded from GitHub.
