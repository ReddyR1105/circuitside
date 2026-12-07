# Paste into Rohan’s Codex

I’m Rohan, GitHub account `ReddyR1105`. Help me implement and verify my work for CircuitSide, the undergraduate CSC 4360 TropicaGuide capstone. The final is due December 13, 2026 at 11:59 p.m. on the course clock. Use [our existing public repository](https://github.com/ReddyR1105/circuitside). Jani is implementing the Firebase side independently.

## Start on my laptop

1. Locate my existing clone and any unpushed work. If necessary, clone the repo. Read the assignment, proposal, repo notes, issues, branches, and PRs. Preserve in-progress work. Report what actually exists, then begin a real open issue.
2. Read `docs/contribution-workflow.md`. Verify the remote, cleanly separate my changes from other work, and check `git var GIT_AUTHOR_IDENT`. My repository-local email must match an email verified on my GitHub account or my exact GitHub-provided noreply address. Ask me if my authenticated identity cannot be confirmed. Continue useful local work while waiting, but pause committing or pushing under an uncertain identity.
3. Work on focused branches from current `origin/main`, such as `rohan/ISSUE-trip-ui`. Use my own account for pushes and reviews. After the first real commit and push, check the GitHub commit page links the author to `ReddyR1105`. Keep full commit SHAs in `docs/evidence/rohan.md`. Use only actual contributions and dates.

## Implement my application work

- Inspect Flutter, Dart, Android SDK, and a device/emulator. Establish a reproducible Flutter Android run from a clean clone. Build the charcoal/cream/red design from the approved wireframes with clear navigation, accessible controls, and visible loading, empty, and failure states.
- Build these eight primary screens and their user flows: Welcome/Login, My Trips, Create or Join, Trip Overview, Itinerary, Activity Discovery, Packing/Checklists, and Recommendations. Support private profile preferences, invite redemption, and viewing/editing a trip according to role. For each workflow, validate normal, invalid, boundary, and failure inputs as applicable.
- Implement persistent trip and itinerary editing through Jani’s contract. Validate time ranges, trip dates, time zone, currency, and transit overlaps. Keep race sessions fixed. Add drag-and-drop for flexible items, keyboard/tap-friendly reorder, and a visible conflict or pending state if a save fails or becomes stale. Preview any move that changes scheduled times.
- Build discovery with category, location, and budget filters plus empty, unavailable, stale, and offline states. Show source and estimated cost. Build checklist and packing controls for assignment, completion, reset/restore, and duplicate errors. Verify the shared workflows across two signed-in accounts after integration.
- Implement the local explainable recommendation engine from the proposal. Filter by hard constraints, rank eligible choices with the documented weighted factors, show reasons and uncertainty, and let users preview before saving. Keep race sessions fixed. Compare against the non-AI budget-and-duration baseline using the 12 fixed scenarios. Record measured feasibility, budget compliance, preference coverage, conflicts, fallback behavior, and one actual failure. Use synthetic fixtures and avoid private traveler data.
- Read Jani’s Firestore and callable contract before integration. If an interface is unfinished, coordinate through its issue and use an explicitly labeled fixture adapter for UI tests. Replace the fixture path in the assessed workflow once the live backend is ready.

## Capture evidence and finish the release

For each issue, make meaningful incremental commits, push early, open a focused PR, request Jani’s review, and link the repeatable test and observed result. Review his work from my account too. Update `docs/evidence/rohan.md` with actual issue, PR, author-linked SHA, verification, and live-demo action. Record my AI assistance, sources, accepted/rejected changes, and checks in `AI_Usage_Log.md`. Coordinate shared file edits to avoid conflicts.

Run Flutter analysis, unit/widget tests, and a clean Android workflow. Test the exact release APK from the merged commit and link it with its SHA/tag and reproduction steps. Prepare slides and the joint 20–25 minute demo from that same build. Use the two exact required undergraduate TropicaGuide questions from the LMS and include one lifecycle question I own. I must explain and modify an owned behavior live. Verify the source, APK, slides, and video are accessible to the instructor. Use `docs/evidence/rubric-index.md` and report every item still open, without claiming a planned or blocked check passed.
