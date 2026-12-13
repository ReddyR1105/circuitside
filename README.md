# CircuitSide

CircuitSide is an Android app for organizing Formula 1 race-weekend trips. It is the undergraduate CSC 4360 Mobile App Development capstone for the TropicaGuide Travel Planner topic.

Travelers will create a trip, invite friends, arrange activities around fixed race sessions, track estimated costs, and coordinate packing and reusable checklists. A small, explainable recommendation engine will rank activities against preference, budget, and schedule constraints.

## Source, APK, and contribution evidence

- [Flutter source on the default branch](https://github.com/ReddyR1105/circuitside/tree/main/lib) and [public commit history](https://github.com/ReddyR1105/circuitside/commits/main/)
- [Tested Android APK](https://github.com/ReddyR1105/circuitside/releases/download/v0.1.0-firebase-spark/CircuitSide_Spark_Dashboard_Emulator.apk) and [release notes with source revision and checksum](https://github.com/ReddyR1105/circuitside/releases/tag/v0.1.0-firebase-spark)
- [Final presentation PowerPoint](https://github.com/ReddyR1105/circuitside/releases/download/v0.1.0-firebase-spark/CircuitSide_Presentation.pptx) and [PDF copy](https://github.com/ReddyR1105/circuitside/releases/download/v0.1.0-firebase-spark/CircuitSide_Final_Presentation.pdf)
- [Flutter PR #9](https://github.com/ReddyR1105/circuitside/pull/9), [Firebase backend PR #10](https://github.com/ReddyR1105/circuitside/pull/10), and [Spark dashboard PR #11](https://github.com/ReddyR1105/circuitside/pull/11)
- [Rohan contribution ledger](docs/evidence/rohan.md) and [Jani contribution ledger](docs/evidence/jani.md)
- [Recommendation evaluation](docs/evidence/recommendation-evaluation.md) and [rubric evidence index](docs/evidence/rubric-index.md)

The Spark APK runs the seeded trip against the Firebase Emulator Suite. The shared Spark project handles the dashboard services. Follow the Firebase setup to start and seed the local backend before launching the APK. The [earlier offline checkpoint](https://github.com/ReddyR1105/circuitside/releases/tag/v0.1.0-offline) is also available. [Firebase setup](docs/firebase/setup.md)

## Project documentation

- [Proposal and acceptance criteria](docs/proposal.md)
- [Architecture and security](docs/architecture.md)
- [Development roadmap](docs/roadmap.md)
- [Run and verify the Android client](docs/android-client.md)
- [Contribution and grading evidence workflow](docs/contribution-workflow.md)
- [Detailed handoff for Rohan](docs/handoff/rohan.md)
- [Detailed handoff for Jani](docs/handoff/jani.md)
- [Undergraduate rubric and submission evidence](docs/evidence/rubric-index.md)
- [AI usage log](AI_Usage_Log.md)

Track implementation in the [issue board](https://github.com/ReddyR1105/circuitside/issues). Each student works from their own GitHub account and links commits, PR reviews, and test results. Keep credentials and private demo data outside the public repository.

## Firebase backend checkpoint

Auth, Firestore, Storage, and Cloud Functions have local emulator evidence. Android mock GitHub sign-in returned to the trip list, and the emulator recorded the GitHub provider and a saved profile for a synthetic identity. Cloud Messaging, Remote Config, and a processed Crashlytics debug crash were verified on Spark. Analytics linking and funnel verification and the hosted presentation video link remain pending. [Firebase contract](docs/firebase/contract.md) · [Jani's two-device evidence](docs/evidence/jani-demo-session.md)
