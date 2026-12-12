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
