# CircuitSide

CircuitSide is an Android app for organizing Formula 1 race-weekend trips. It is the undergraduate CSC 4360 Mobile App Development capstone for the TropicaGuide Travel Planner topic.

Travelers will create a trip, invite friends, arrange activities around fixed race sessions, track estimated costs, and coordinate packing and reusable checklists. A small, explainable recommendation engine will rank activities against preference, budget, and schedule constraints.

## Source, APK, and contribution evidence

- [Flutter source on the default branch](https://github.com/ReddyR1105/circuitside/tree/main/lib) and [public commit history](https://github.com/ReddyR1105/circuitside/commits/main/)
- [Tested Android offline checkpoint](https://github.com/ReddyR1105/circuitside/releases/tag/v0.1.0-offline) with its source revision and APK checksum
- [Implementation PR #9](https://github.com/ReddyR1105/circuitside/pull/9), [Rohan contribution ledger](docs/evidence/rohan.md), and [Jani contribution ledger](docs/evidence/jani.md)
- [Recommendation evaluation](docs/evidence/recommendation-evaluation.md) and [rubric evidence index](docs/evidence/rubric-index.md)

The Android checkpoint runs with a labeled local trip and sample catalog. Connected Firebase collaboration, teammate verification, slides, and the final demo are tracked in [Issue #8](https://github.com/ReddyR1105/circuitside/issues/8). See [Android setup and verification](docs/android-client.md) for the source build.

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

See [Firebase contract](docs/firebase/contract.md), [emulator setup](docs/firebase/setup.md), and [Jani's actual verification and remaining blockers](docs/evidence/jani.md). The connected Android release remains pending; the offline APK does not establish Firebase integration.
