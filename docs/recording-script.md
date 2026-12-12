# CircuitSide read-along script

**One recording · both presenters · target 24:30.** Open this file in a side window. Brackets are screen actions. Read or adapt each line while showing the corresponding evidence. Record slides 1–17. Slides 18–34 are reference evidence.

**Recording setup:** Rohan runs CircuitSide, the slides, the code, and Firebase on his Windows laptop. Jani records the shared Windows screen and both speakers’ audio from his Mac. Do a 10-second test recording and play it back before starting. Keep the app, Chrome, and the emulator logs on the screen being shared. If you run locally on a different laptop, install the public `v0.1.0-firebase-spark` APK and start and seed the matching backend from that tag. The older two-device rehearsal and the earlier short MP4 use older builds.

Open the [public code links for recording](https://github.com/ReddyR1105/circuitside/blob/main/docs/evidence/rubric-index.md#open-the-code-during-recording) in Chrome on the recording laptop. Use the links to show the code. Open the matching files in your local editor for the two temporary changes, run the tests, and restore the edits afterward.

## 00:00–02:30 · Slides 1–4 · Both

**Rohan:** “I’m Rohan Reddy Gosangi. This is CircuitSide, our shared race-weekend trip planner. Travelers can organize their itinerary, see what fits their budget, and keep one shared packing list. My work was the Flutter app, Android build, and recommendation logic.”

**Jani:** “I’m Het Jani. I worked on the Firebase backend, including invitations, access roles, shared edits, and emulator testing. I’ll answer TRO-U1 and UG-05. Rohan will answer TRO-U2 and UG-03.”

[Slide 4. Rohan opens [PR #9](https://github.com/ReddyR1105/circuitside/pull/9) and [commit `bb180d8`](https://github.com/ReddyR1105/circuitside/commit/bb180d8). Jani opens [PR #10](https://github.com/ReddyR1105/circuitside/pull/10) and [commit `d94363f`](https://github.com/ReddyR1105/circuitside/commit/d94363f). Say which files each of you reviewed and can explain. The source records Codex-assisted work.]

## 02:30–06:00 · Slides 5–9 · Design and code

**Rohan:** “UG-03 asks how a user action goes from the Flutter widget to Firestore and back. This wireframe is the editor. When someone taps Save, the app passes an edit to `CircuitRepository.editTrip`. In the connected build the repository calls the backend, then uses the returned state and Firestore listener to refresh the trip.”

[Rohan opens [the widget’s loading and error handling](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/lib/trip_screen.dart#L31-L63), then [the repository’s `editTrip` method](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/lib/repository.dart#L444-L463) and [Firestore listener](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/lib/repository.dart#L212-L235).]

**Jani:** “UG-05 asks for a normal case and an edge case. Here’s the `editTrip` callable in `functions/index.js`. It verifies who is making the change and checks the trip role. An owner or editor can write. The transaction either applies a compatible edit or rejects a conflict.”

[Jani opens [the Firebase `editTrip` handler](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/functions/index.js#L110-L154) and [the Firestore rules](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/firestore.rules#L14-L25). Point to the role check and transaction.]

## 06:00–10:30 · Slide 10 and both Android devices · Jani answers TRO-U1

**Jani:** “I’ll edit our itinerary and packing list. Here’s the owner account on the first emulator and the editor on the second. I’ll change a stop’s date, then have the editor update a packing item. Watch the owner’s list update. When I reopen the trip, the saved change is still there.”

[Show the owner/editor accounts without showing credentials or invite codes. Change the date, show a packing update reaching both devices, then reopen the trip to show persistence. For the unavailable stop, open **Suggest → December 12**, set **After** to **5:00 PM**, leave **Before** at **6:00 PM**, and expand **Why were options excluded?**. Show City market’s no-open-slot message. Slide 34 shows the verified screen.]

**Jani:** “In the two-client conflict test, each edit changed a different field and both persisted. Two edits to the same field produced one success and one rejected edit. The backend test is our evidence for that exact conflict.”

[Jani opens [the two-client conflict test](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/functions/test/flow.integration.js#L300-L335) and points to the success and `functions/aborted` assertions.]

## 10:30–15:00 · Slides 11–13 and Firebase · Jani

**Jani:** “This build is running against the local Firebase Emulator Suite. We can see the signed-in demo account, the packing item in `trips/demo-montreal`, and the edit in the Functions log.”

[Show the app write, the Firestore field, and the callable log in the [local Emulator Suite](http://127.0.0.1:4000) on Rohan’s laptop. Slide 23 has backup screenshots. The photo permissions and both trigger demonstrations require the updated backend from the release tag. On that backend, open **Trip photo**, upload an image, and download it after reopening. Slide 30 has validation screenshots. Show local logs for the [trip creation trigger](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/functions/index.js#L101-L109) and [edit notification trigger](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/functions/index.js#L263). External push is disabled in the emulator.]

**Jani:** “The local build also passed a test that reset a synthetic account’s password, then signed in with the new password. On the Spark dashboard build we received a live topic notification, followed the link back to trips, changed the Remote Config travel buffer from 15 to 25 minutes, and saw our forced crash in the Crashlytics console. The Analytics funnel still needs verification. The GitHub provider browser opened, and a complete social sign-in still needs verification.”

[Jani opens the [CircuitSide Firebase Console](https://console.firebase.google.com/project/circuitside-rgg-261208/overview) and the [processed Crashlytics test report](https://console.firebase.google.com/project/circuitside-rgg-261208/crashlytics/app/android:com.circuitside.circuitside/issues/ece9690113b884780b157ecd849ebd37). These tabs require project access.]

## 15:00–19:00 · Slides 14–15 and Suggest · Rohan answers TRO-U2

**Rohan:** “I’ll change a preference in Suggest. With Food selected, the app offers City market at an estimated CAD 12 and shows the proposed time, travel time, and preference match. I can preview it before saving.”

[Restore the start to **9:00 AM** for a positive suggestion and preview it. To show missing data, expand **Why were options excluded?** and point to the Circuit shuttle’s message asking the traveler to confirm hours or travel time. Show the manual discovery option and the comparison on slide 15.]

**Rohan:** “We ran 12 fixed simulated cases. The ranker offered suggestions in eight cases, and all eight were feasible. The simpler time-and-budget filter offered eleven suggestions, of which eight were feasible. All the suggestions stayed within budget. Mean preference fit was 0.63 for the ranker and 0.41 for the baseline. The ranker offered fewer suggestions. Missing transit information leads to manual browsing. The evaluation uses synthetic scenarios and travel preferences.”

[Rohan opens [the ranker and rule-based baseline](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/lib/recommendations.dart#L144-L238) and [the 12-case evaluation results](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/docs/evidence/recommendation-evaluation.md).]

## 19:00–22:30 · Slide 16 · Both finish lifecycle answers

**Rohan:** “To finish UG-03, the UI displays progress while Save runs. The repository updates screen state when the callable returns or a Firestore snapshot arrives. If the save fails, the UI explains the error.”

[Show a success and a failure such as a denied edit or lost connection. In the local editor, open the files shown in [Rohan’s fallback message](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/lib/recommendations.dart#L148-L156) and [missing-transit case 09](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/test/recommendations_test.dart#L120-L135). Temporarily change the message, add an assertion for the new value in `excluded`, run `flutter test test/recommendations_test.dart`, and restore both files.]

**Jani:** “To finish UG-05, the normal editor write reached both listeners as expected. The edge test made two competing edits to the same field. Exactly one succeeded and the other returned `functions/aborted`. This test catches a silent overwrite regression.”

[Show the actual assertions. In the local editor, open the files shown in [Jani’s invite-expiry policy](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/functions/invite-policy.js#L1-L9) and [expiry test](https://github.com/ReddyR1105/circuitside/blob/v0.1.0-firebase-spark/functions/test/invite-policy.test.js#L1-L12). Temporarily change the expiry from 24 hours to five minutes, adjust the test expectation, run `node --test functions/test/invite-policy.test.js`, and restore both files.]

## 22:30–24:30 · Slide 17 · Both close

**Rohan:** “Our public repository shows both contributors’ commits and the AI usage log. We verified the app saving and reopening a packing item, and the emulator-backed image workflow uploaded and downloaded a real PNG.”

**Jani:** “The two-device rehearsal demonstrated packing sync and role enforcement. The no-billing build uses local emulators for trip data, and we verified three dashboard services on Spark. Our remaining checks are the Analytics funnel and complete social sign-in.”

[Show the [public source](https://github.com/ReddyR1105/circuitside), [APK and slides](https://github.com/ReddyR1105/circuitside/releases/tag/v0.1.0-firebase-spark), and [AI usage log](https://github.com/ReddyR1105/circuitside/blob/main/AI_Usage_Log.md). After exporting the joint video, add the accessible video URL and check that the intended audience can view it.]

## App footage to edit into the joint recording

Use `CircuitSide_Live_Demo_Insert.mp4` as cutaways over the presenters’ narration. Its 1:32 of footage fits within the planned 24:30 recording. The first five segments are from the earlier Android rehearsal. The final segment is from the published APK.

For clean edits, say **“Demo start, shared trip”** at slide 10, **“Demo start, Firebase”** at slide 12, and **“Demo start, recommendation”** at slide 14. Pause for two seconds, then continue narrating. Keep the screen and microphone recording while showing the remaining app, Firebase, and code evidence. Save the original recording file so the app cutaways can replace the slide picture while preserving your voices.

| Insert time | Main recording section | Footage |
| --- | --- | --- |
| 0:00–0:43 | Jani, around 6:00 | Packing save and reopen, then the itinerary date change |
| 0:43–0:59 | Jani, around 10:30 | Matching Firestore record and JSON snapshot read |
| 0:59–1:16 | Rohan, around 15:00 | City market recommendation and preview |
| 1:16–1:32 | Jani or Rohan, during either required topic answer | Unavailable City market and missing shuttle data on the published APK |

For the live walkthrough, also show two-device updates and the conflict behavior, the photo upload and download, and the verified Spark services. Slides 30–34 back up those sections. Leave time for both owned code changes and the final reflection.
