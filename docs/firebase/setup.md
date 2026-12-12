# Firebase setup and connected build handoff

Use Node 24, Java 21 or newer, Firebase CLI, and the Flutter/Android versions in `docs/android-client.md`.

```sh
npm ci --prefix functions
npm test --prefix functions
firebase emulators:exec --project demo-circuitside --only auth,firestore,functions,storage 'npm run test:integration --prefix functions'
```

For interactive demonstration, keep emulators running in one terminal:

```sh
firebase emulators:start --project demo-circuitside --only auth,firestore,functions,storage
```

In another terminal, from the repository root:

```sh
(cd functions && GCLOUD_PROJECT=demo-circuitside FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9099 FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 node seed.js)
emulatorKey=$(printf 'AIza%035d' 0 | tr '0' 'A')
flutter run --dart-define=FIREBASE_PROJECT_ID=demo-circuitside --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2 --dart-define=FIREBASE_STORAGE_BUCKET=demo-circuitside.appspot.com "--dart-define=FIREBASE_API_KEY=$emulatorKey"
```

Read `.emulator-data/demo-access.json` locally for generated passwords and invite codes. Do not commit or show passwords in the final video. Seed is repeatable for accounts and initial trip creation, but does not reset completed edits or memberships; restart without imported data for a fresh walkthrough. Emulator data is ephemeral unless explicitly exported. Tests use isolated random accounts/trips and do not reset the demonstration.

Use two Android emulators, each reaching laptop host via `10.0.2.2`. Physical devices need reachable host routing; do not expose emulators publicly. The debug manifest permits emulator cleartext traffic. Emulator UI: http://127.0.0.1:4000.

## Live environment decisions still required

No identifiable CircuitSide Firebase project was available to the signed-in account during inspection. The team must supply the intended project, grant access, choose its region and billing arrangement, and enable email/password Auth and Firestore/Storage. Do not repurpose unrelated coursework projects. Configure Android application ID `com.circuitside.circuitside` and its native Firebase configuration. Confirm current billing prerequisites in the Firebase console before provisioning/deploying. No live resources or charges were created in this work.

For a cloud APK, confirm the exact project ID with both teammates and reuse the registration for `com.circuitside.circuitside`. Keep a private JSON file outside the repo with the five client defines in [Android client](../android-client.md). Omit FIREBASE_EMULATOR_HOST entirely. Use `flutter build apk --debug --dart-define-from-file="$HOME/.circuitside/cloud.json"` after native Firebase configuration. Do not include server keys. Verify the APK hash and test all eight services against that same binary.

After project and access are established, deploy the reviewed rules/functions using an explicit real project ID. Cross-service Storage rules require Firestore access permissions. Provide the client Dart defines listed in `docs/android-client.md`; complete native Google services/Crashlytics setup. A debug emulator APK does not establish live service behavior.

Auth, Firestore, callable Functions and Storage have emulator evidence. FCM delivery, Remote Config fetch/activation, Analytics DebugView, Crashlytics crash/report/relaunch, provider APIs, production IAM and deployment remain live-only verification tasks. The backend now has an opt-in notification delivery trigger with fixture tests; neither those tests nor client registration demonstrates live FCM delivery. Follow [service verification](service-verification.md).

For the exact submission APK: build from a reviewed commit, record full SHA, Flutter version, build command, APK SHA-256, application ID, version and Firebase project. Install that file on both devices; perform the checklist in the recording script, force-stop and relaunch, then record results. Rohan owns Android integration/build; Jani owns backend explanation and evidence. Do not mark this pairing complete until both people actually perform it.

The December 11 local demo/test data was exported successfully to ignored `.emulator-data/export`. To resume that local state after stopping, add `--import=.emulator-data/export` to `firebase emulators:start`. A fresh session without import is preferable for a clean walkthrough. Exported Auth data and local passwords must remain private.

## Android emulator API key and build fallback

Android requires an API-key-shaped value even with the Auth emulator. `scripts/build-connected-demo.sh` generates the synthetic value `AIza` followed by 35 `A` characters and supplies it only with the demo project/host defines. It is not a live Firebase API key; do not use it in a cloud build. The GitHub workflow `.github/workflows/firebase-demo-apk.yml` runs the same helper with Flutter 3.47.4 and uploads the debug APK plus source SHA, Flutter version and SHA-256 for local installation when the laptop SDK/disk is insufficient.

Real-project access check: Android app listing for `circuitside-rgg-261208` returned HTTP 403 PERMISSION_DENIED to the signed-in Firebase account. The project owner must grant this account access before live service configuration or billing status can be inspected. No billing or cloud deployment changes were made.
