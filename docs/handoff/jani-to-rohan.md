# Jani → Rohan handoff, December 11, 2026

Published [full setup, final test results and recording script](https://github.com/ReddyR1105/circuitside/issues/1#issuecomment-7629981584).

Published coordination: [Issue #1 contract and demo details](https://github.com/ReddyR1105/circuitside/issues/1#issuecomment-7629793613).

Published branch: [`jani/1-firebase-contract`](https://github.com/ReddyR1105/circuitside/tree/jani/1-firebase-contract). First [implementation commit](https://github.com/ReddyR1105/circuitside/commit/d94363fa14ed9b806bc32fad62d7d50af6ed8e0a) is verified author-linked to het1406, with git author Het Jani and GitHub noreply email. Attribution is resolved. [PR #10](https://github.com/ReddyR1105/circuitside/pull/10) is open and your review is requested.

Review [contract](../firebase/contract.md), [setup](../firebase/setup.md), [evidence](../evidence/jani.md), and [7:20 recording script](jani-recording.md). Six callable operations preserve the current Flutter adapter interface. Member read rules protect aggregate and nested records; callable transactions handle shared mutations and operation receipts; Storage uses current Firestore membership. The demo seed generates private local passwords and one-use codes.

Integration request: supply the team Firebase project/access and build the Android debug emulator target with project `demo-circuitside`, host `10.0.2.2`, storage bucket `demo-circuitside.appspot.com`. Run the two-account flow and capture the exact APK SHA-256, source SHA, device IDs, build command and results. Emulator JavaScript SDK checks do not replace APK evidence. No Flutter executable was available on Jani's current PATH during setup.

Client follow-up: retain a pending Edit/opId across transport retries and restart if the team wants that stronger guarantee. Today a new UI action can generate a new operation ID. On lost join response, refresh the member trip query because invite replay intentionally fails. Checklist task arrays conflict as a whole. No live discovery provider has been implemented. An opt-in FID notification sender is now implemented and fixture-tested; live delivery is pending; the client fallback and notification registration alone do not demonstrate those integrations.

Recording split: Jani shows authentication/authorization, invites, two-client editing, denial/retry/concurrency tests and invitation-expiry code change. Rohan shows Android UX, drag/reorder, offline state, ranking/evaluation and his own code change. Retrieve the exact two undergraduate topic questions and lifecycle options from LMS; assign both topic questions and one lifecycle answer per person before recording.

Live verification outstanding: production Auth/Firestore/Functions/Storage deployment, FCM delivery and permission denial, Remote Config activation/failure/defaults, Analytics event arrival, Crashlytics crash/relaunch/report, and any real discovery/travel provider. The final video, slides, release APK and paired run remain open in the rubric.

Follow-up: added installation-ID metadata to the Android manifest to match existing register/onRegistered calls. XML parsed; please run the connected Android build. [Service checks](../firebase/service-verification.md) now specify all eight services. Jani clarified that the two required team topic questions are separate from each presenter’s lifecycle answer; keep exact LMS prompts and timezone pending.

Latest reproduction: 13 unit/fixture and 16 reported emulator tests pass; seed reran. Both Android emulators booted, but local Flutter/Dart is too old and disk space is under 1 GiB. Please build from the PR head using [exact build instructions and 90-second script](jani-short-demo.md), return APK plus SHA-256, and pair on installation and the two-screen walkthrough. This is a build coordination request, not a claim that pairing occurred.

[Publication handoff sent in Issue #1](https://github.com/ReddyR1105/circuitside/issues/1#issuecomment-7638859293). Awaiting Rohan’s build/review/pairing response.
