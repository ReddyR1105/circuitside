# Firebase setup and connected build handoff

Use Node 24, Java 21 or newer, Firebase CLI, and the Flutter/Android versions in `docs/android-client.md`.

## No-billing demo

Use the `demo-circuitside` emulator project and the connected debug APK from
`sh scripts/build-connected-demo.sh`. On a trip, the **Trip photo** section
allows an owner or editor to pick, upload, and download one shared image.
Viewers can download it. The Storage rules deny viewer uploads and outsider reads.

Create a trip to invoke `recordTripCreation` and inspect `system/creation`
under that trip. Save a trip edit to invoke `notifyTripEdit`. That trigger
intentionally skips external push delivery in the emulator. The trip feed uses
the membership/start-date composite index declared in `firestore.indexes.json`.
The Firestore emulator exercises the query and rules but does not build
production composite indexes.

For GitHub sign-in, the Auth emulator uses a synthetic provider account.
Password reset links appear in the emulator logs. Do not show the reset link or
its code in the recording. Deployed Storage and Cloud Functions need Blaze.
Live Cloud Messaging, Remote Config, Analytics, and Crashlytics require separate
service verification.

### Spark dashboard build

This build keeps trip Auth, Firestore, Functions, and Storage in the local
emulators. Its default Android Firebase app connects the four dashboard SDKs to
the registered Spark project. Use synthetic accounts and a demo device.

Download the Android `google-services.json` into `android/app`. The file is
ignored by Git. Start and seed the local emulators, then build with:

```sh
demoKey=$(printf 'AIza%035d' 0 | tr '0' 'A')
CIRCUITSIDE_NATIVE_FIREBASE=true flutter build apk --debug \
  --dart-define=FIREBASE_DASHBOARD_DEMO=true \
  --dart-define=FIREBASE_PROJECT_ID=demo-circuitside \
  "--dart-define=FIREBASE_API_KEY=$demoKey" \
  --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2 \
  --dart-define=FIREBASE_STORAGE_BUCKET=demo-circuitside.appspot.com
```

- **Messaging:** Enable notifications in the app profile. Send a topic
  notification to `circuitside-demo` with custom data key `link` and value
  `circuitside://trips`. Verify both the foreground alert's **Open trips**
  action and the system notification's tap behavior. Send generic content only.
- **Remote Config:** Publish a numeric `minimum_transfer_minutes` value in the
  cloud project. In the app profile select **Fetch Firebase Remote Config**.
  Check the confirmed value and recomputed suggestions.
- **Analytics:** Link the project to Analytics. Create a trip, preview a
  suggestion, and save it. Verify `trip_created`, `suggestion_preview`, and
  `suggestion_saved` in DebugView, then verify the corresponding funnel.
- **Crashlytics:** Confirm **Force test crash** in the profile of the debug APK.
  Relaunch it and verify the processed report in Crashlytics.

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

## Spark validation and hosted backend setup

The Android app registration in `circuitside-rgg-261208` supports the Spark dashboard build described above. Live FCM topic delivery, Remote Config fetch, and a processed Crashlytics debug report were verified. Analytics linking and a populated funnel are pending. This workflow runs Auth, Firestore, Functions, and Storage locally and keeps the project on Spark.

For a cloud APK, confirm the exact project ID with both teammates and reuse the registration for `com.circuitside.circuitside`. Keep a private JSON file outside the repo with the five client defines in [Android client](../android-client.md). Omit FIREBASE_EMULATOR_HOST entirely. Use `flutter build apk --debug --dart-define-from-file="$HOME/.circuitside/cloud.json"` after native Firebase configuration. Do not include server keys. Verify the APK hash and test all eight services against that same binary.

After project and access are established, deploy the reviewed rules/functions using an explicit real project ID. Cross-service Storage rules require Firestore access permissions. Provide the client Dart defines listed in `docs/android-client.md`; complete native Google services/Crashlytics setup. A debug emulator APK does not establish live service behavior.

Auth, Firestore, Functions and Storage have emulator evidence. The two Firestore triggers run locally, with external notification delivery disabled. The separate Spark dashboard build demonstrated real FCM topic delivery. Verify the full provider sign-in, Analytics and any hosted backend flows separately. Follow [service verification](service-verification.md).

For the exact submission APK: build from a reviewed commit, record full SHA, Flutter version, build command, APK SHA-256, application ID, version and Firebase project. Install that file on both devices; perform the checklist in the recording script, force-stop and relaunch, then record results. Rohan owns Android integration/build; Jani owns backend explanation and evidence. Do not mark this pairing complete until both people actually perform it.

The December 11 local demo/test data was exported successfully to ignored `.emulator-data/export`. To resume that local state after stopping, add `--import=.emulator-data/export` to `firebase emulators:start`. A fresh session without import is preferable for a clean walkthrough. Exported Auth data and local passwords must remain private.

## Android emulator API key and build fallback

Android requires an API-key-shaped value even with the Auth emulator. `scripts/build-connected-demo.sh` generates the synthetic value `AIza` followed by 35 `A` characters and supplies it only with the demo project/host defines. It is not a live Firebase API key; do not use it in a cloud build. The GitHub workflow `.github/workflows/firebase-demo-apk.yml` runs the same helper with Flutter 3.47.4 and uploads the debug APK plus source SHA, Flutter version and SHA-256 for local installation when the laptop SDK/disk is insufficient.

If Android app listing for `circuitside-rgg-261208` returns HTTP 403 to a teammate, have the project owner check that teammate’s access. The prebuilt emulator APK can be installed without teammate console access.
