# Undergraduate rubric evidence index

- **Offline checkpoint:** [v0.1.0-offline](https://github.com/ReddyR1105/circuitside/releases/tag/v0.1.0-offline)
- **Connected release and APK:** [Spark release with source revision and APK hash](https://github.com/ReddyR1105/circuitside/releases/tag/v0.1.0-firebase-spark). The exact APK opened the trip and fetched live Remote Config on Windows.
- **Jani backend checkpoint:** [13 unit/fixture tests and 15 emulator workflows](jani.md) and [first implementation commit](https://github.com/ReddyR1105/circuitside/commit/d94363fa14ed9b806bc32fad62d7d50af6ed8e0a), author-linked to het1406. [Two-device Android evidence](jani-demo-session.md)
- **Slides:** [CircuitSide final presentation](https://github.com/ReddyR1105/circuitside/releases/download/v0.1.0-firebase-spark/CircuitSide_Final_Presentation.pdf)
- **Demo video:** Pending

Link only evidence that exists. An open item below means it still needs verification. Use [Rohan's ledger](rohan.md) and [Jani's ledger](jani.md) for individual issue, PR, commit, test, and review links.

| Criterion | Points | Evidence to link | Status |
| --- | ---: | --- | --- |
| Engagement and Collaboration | 10 | [Author-linked commits and tests](rohan.md), [PR #9](https://github.com/ReddyR1105/circuitside/pull/9), and [task issues](https://github.com/ReddyR1105/circuitside/issues) | Rohan and Jani's original commits are both on public `main`. [PR #10](https://github.com/ReddyR1105/circuitside/pull/10) preserves the backend history. |
| Understanding of Concepts | 15 | Each owner traces a user action through UI, state, Firebase, and security, then modifies it in the live demo | Open |
| Application and Firebase Integration | 15 | [Setup and verification](../firebase/setup.md) | Local Auth, Firestore, Storage, and Functions. Live FCM, Remote Config, and Crashlytics. Complete social sign-in and Analytics funnel pending. |
| Creativity in Problem-Solving | 10 | Drag-and-drop, real-time edits, nested trip records, and simultaneous editing. Explain decisions and show improved user outcomes | Open |
| Featured AI Logic | 15 | [In-app ranking, 12 fixtures, baseline, and fallback](recommendation-evaluation.md) | On the public APK, open Montréal → Suggest for December 12 and set 17:00–18:00. Expand **Why were options excluded?** to show the City market’s unavailable slot and Circuit shuttle’s missing-data prompt. Owner demonstration in the joint recording remains open. |
| Reliability and Testing | 10 | [Analyzer, Flutter tests, and installed Android checkpoint](rohan.md) | Offline verification recorded. Jani emulator SDK two-account checks passed; [two-device Android packing](jani-demo-session.md) passed. Live checks open. |
| Milestones and Scope Delivery | 10 | Dated sprint evidence, scoped issues, clean-build release, tested APK, slides, and accessible video | Open |
| Code Quality and Security | 5 | Fresh-clone setup, readable Dart and Functions, least-privilege rules, no committed secrets | Open |
| AI Transparency and Ownership | 5 | Actual AI use, sources, accepted and rejected changes, human verification, and member explanations | Open |
| Presentation and Reflection | 5 | 20–25 minute demo, both required TropicaGuide questions, each presenter’s lifecycle question, and honest limitations | Open |

## Functional coverage

| Requirement | Primary role | Evidence |
| --- | --- | --- |
| Authentication and traveler profiles | Jani service, Rohan UI | [Emulator checks](jani.md); Android/live pending |
| Trip and itinerary management | Rohan UI, Jani persistence | Pending |
| Activity discovery | Jani adapter, Rohan UI | Pending |
| Collaborative trip management | Jani service, Rohan UI | [Emulator invites/roles/concurrency](jani.md); Android pending |
| Reusable travel checklists | Jani service, Rohan UI | [Emulator reset/restore and unit boundaries](jani.md); template UI pending |
| Collaborative packing | Jani service, Rohan UI | [Emulator duplicate/retry/assignment checks](jani.md); device demo pending |
| Featured AI Logic | 15 | [In-app ranking, 12 fixtures, baseline, and fallback](recommendation-evaluation.md) | Offline verification recorded. Owner demonstration open. |
| Drag-and-drop itinerary | Rohan | Pending |
| Real-time editing | Jani sync, Rohan UI | [Two SDK listeners](jani.md); Android pending |
| Nested trip structures | Jani | [Nested event/task emulator reads](jani.md); review pending |
| Simultaneous edits and merge conflicts | Jani service, Rohan feedback | [Concurrent field merge/conflict tests](jani.md); UI pending |

## Open the code during recording

These links open the exact source revision for the public Spark APK. Open the relevant tabs before recording. For the live changes, open the same files in your local editor so you can run the tests and restore the temporary edits.

| Who and when | Open on GitHub | What to point out |
| --- | --- | --- |
| Rohan, slide 7, UG-03 | [Flutter loading and error state](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/lib/trip_screen.dart#L31-L63) · [Repository edit](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/lib/repository.dart#L444-L463) · [Firestore listener](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/lib/repository.dart#L212-L235) | Trace Save into the `editTrip` callable and show how returned data and snapshots update the screen. |
| Jani, slides 8 and 18 | [Firebase edit handler](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/functions/index.js#L110-L154) · [Security rules](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/firestore.rules#L14-L25) | Show the server role check, transaction, and rules that restrict client access. |
| Jani, slides 11–13 | [Creation trigger](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/functions/index.js#L101-L109) · [Edit notification trigger](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/functions/index.js#L263) · [Storage rules](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/storage.rules#L12-L19) | Match each trigger to a local emulator log. Show upload, download, and role behavior. |
| Rohan, slides 14–15, TRO-U2 | [Ranker, fallback, and baseline](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/lib/recommendations.dart#L144-L238) · [Evaluation results](recommendation-evaluation.md) | Point to filters, scoring, and the missing-data fallback. Show the actual recommendation and evaluation. |
| Jani, slides 16 and 20, UG-05 | [Two-client conflict test](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/functions/test/flow.integration.js#L300-L335) | Point to both independent fields persisting, then one success and one `functions/aborted` result for competing changes. |
| Rohan, slide 16, live change | [Fallback message](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/lib/recommendations.dart#L148-L156) · [Missing-transit fixture](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/test/recommendations_test.dart#L120-L135) | In your editor, vary the fallback message, check case 09, and restore the change. Run `flutter test test/recommendations_test.dart`. |
| Jani, slide 16, live change | [Invite validity policy](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/functions/invite-policy.js) · [Expiry test](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/functions/test/invite-policy.test.js#L1-L12) | In your editor, temporarily change invitation expiry and adjust the test expectation. Run `node --test functions/test/invite-policy.test.js`, explain the result, then restore both files. |

Recording references are separate from code: [presentation and Android APK](https://github.com/ReddyR1105/circuitside/releases/tag/v0.1.0-firebase-spark) · [Firebase setup](../firebase/setup.md)
