# Paste into Jani’s Codex

I’m Jani, Rohan’s teammate on CircuitSide, the undergraduate CSC 4360 TropicaGuide capstone. The final is due December 13, 2026 at 11:59 p.m. on the course clock. Use [our existing public repository](https://github.com/ReddyR1105/circuitside). Rohan is implementing the Flutter app and recommendations independently.

## Start on my laptop

1. Locate my existing clone and any unpushed work. If necessary, clone the repo. Read the assignment, proposal, repo notes, issues, branches, and PRs. Preserve in-progress work. Report what exists and begin a real open issue.
2. Read `docs/contribution-workflow.md`. Verify that my authenticated GitHub account has push access. Check `git var GIT_AUTHOR_IDENT`. Set repository-local `user.name` and the exact email GitHub verifies for my account, preferably my GitHub-provided noreply email. Ask me for my handle or have me accept the collaborator invite if needed. Continue local work while access is pending. Do not push with Rohan’s account or credentials.
3. Work on focused branches from current `origin/main`, such as `jani/ISSUE-trip-access`. After the first real commit and push, verify that the GitHub commit author links to my own profile. Update `docs/evidence/jani.md` with my confirmed handle and full SHA links. Record only actual work done by me.

## Implement my Firebase work

- First publish a small, reviewable integration contract for Rohan. Specify collection paths, field types, auth roles, state/version fields, callable request and response shapes, and stable error codes. Include a minimal seeded trip and a way to run locally. Verify the contract with Rohan before incompatible changes.
- Implement Firebase Authentication and private traveler profiles. Set default-deny Firestore and Storage rules. Authorize active trip members and differentiate owner, editor, and viewer. Use expiring, single-use invitations with permissions enforced server-side. Test invalid, expired, reused, unauthorized, and revoked access.
- Implement nested trip records, itinerary/day versions, live subscriptions, and validated callable write commands. Separate date/time from visual ordering and use the trip’s time zone. Keep race sessions fixed. Validate authority, time constraints, and version in the transaction. Use an operation ID for replay safety. Merge independent edits only when invariants hold. Return an explicit conflict for incompatible or stale edits.
- Implement reusable checklist templates, task assignments, reset/restore, and shared packing. Prevent case- or whitespace-variant duplicates. Ensure repeated completion and retry commands settle on one consistent state. Keep member assignments and restore snapshots private to the trip.
- Implement activity discovery and travel-time adapters through server-side credentials, timeouts, and a labeled fixture fallback. Store source/freshness as allowed. Plan and verify all eight required Firebase services: Authentication, Firestore, Storage, FCM, Functions, Remote Config, Analytics, and Crashlytics. App Check is optional. Keep secrets, signing files, student IDs, and private user data out of the public repository.
- Run local Firebase Emulator Suite tests for permissions, transactions, replay, and two-user conflicts. Use a service-connected Android build for checks requiring real FCM, Remote Config, Analytics, Crashlytics, or actual deployment. Exercise offline/reconnect, denied notifications, an exhausted provider or network failure, and a stale timestamp. Clearly mark each real versus simulated dependency.

## Capture evidence and finish the release

For each issue, make meaningful incremental commits, push early, open a focused PR, request Rohan’s review, and link the repeatable test and observed result. Review his work using my account. Update `docs/evidence/jani.md` with actual issue, PR, author-linked SHA, verification, and live-demo action. Record my AI assistance, sources, accepted/rejected changes, and checks in `AI_Usage_Log.md`. Coordinate shared file edits to avoid conflicts.

Document how a reviewer can run Firebase from a clean clone and which cloud resources are needed. Help Rohan install and verify the final APK, coordinate slides, and record a 20–25 minute joint demo. Demonstrate a two-account flow, trace one owned operation through authorization and persistence, and modify one behavior live. Answer an owned lifecycle question and coordinate the two exact required undergraduate TropicaGuide questions from the LMS. Use `docs/evidence/rubric-index.md` to link actual releases, tests, and presentations and identify anything unverified.
