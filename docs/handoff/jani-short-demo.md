# Het Jani — 90 seconds within the four-minute demo

This requested short version is separate from the 20–25 minute course recording confirmed in the supplied brief. It does not replace that submission requirement. The longer owned code change remains in [Jani recording script](jani-recording.md). Exact required topic questions, each presenter's lifecycle prompt and course-clock timezone remain pending LMS details.

## Current checkpoint

PR: [#10](https://github.com/ReddyR1105/circuitside/pull/10), reviewer ReddyR1105 requested.

First author-linked implementation commit: https://github.com/ReddyR1105/circuitside/commit/d94363fa14ed9b806bc32fad62d7d50af6ed8e0a (GitHub author: het1406; git author: Het Jani).

Backend: 13/13 unit/fixture tests and 16/16 reported emulator tests passed on rerun. Seed `demo-montreal` succeeded. Two Android emulators booted (`emulator-5554`, `emulator-5556`), but CircuitSide did **not** run: local Flutter 3.35.7 includes Dart 3.9.2, whereas `pubspec.yaml` requires ^3.13.3. The second incomplete SDK is also too old. Disk space after launching devices and clearing npm's regenerable cache was about 888 MiB. No APK was built, installed or visually demonstrated in this session.

## Build and pair with Rohan

Use the coordinated Flutter version from `docs/android-client.md` (3.47.4 / Dart 3.13.3), or verify a newer compatible SDK with the team. Do not lower pubspec constraints to force the old SDK to resolve. From repo root:

```sh
sh scripts/build-connected-demo.sh
```

That runs pub get, analyzer, Flutter tests, and this exact build command:

```sh
flutter build apk --debug \
  --dart-define=FIREBASE_PROJECT_ID=demo-circuitside \
  --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2 \
  --dart-define=FIREBASE_STORAGE_BUCKET=demo-circuitside.appspot.com
```

Expected output **if successful**: `build/app/outputs/flutter-apk/app-debug.apk`. This is an emulator-connected debug APK, not a live-production or final submission APK. The script prints source SHA and APK SHA-256 after a successful build. Actual build completion and hash are pending.

Start the Firebase emulators and seed per [setup](../firebase/setup.md). Build on Rohan's compatible laptop if local SDK/space remain blocked; transfer the exact APK back to this laptop and verify its SHA-256 before installing the same file on both emulators:

```sh
adb -s emulator-5554 install -r build/app/outputs/flutter-apk/app-debug.apk
adb -s emulator-5556 install -r build/app/outputs/flutter-apk/app-debug.apk
adb -s emulator-5554 shell am start -n com.circuitside.circuitside/.MainActivity
adb -s emulator-5556 shell am start -n com.circuitside.circuitside/.MainActivity
```

Use `adb` from the Android SDK platform-tools directory if absent from PATH. Android emulator host `10.0.2.2` reaches Firebase on the laptop running the devices, regardless of which laptop built the APK. Record the actual source SHA, APK hash, device IDs, successful install output and observed screens. No paired verification is complete until performed.

## Timed script (rehearse to 90 seconds)

Use the device version only after the build succeeds and the walkthrough is verified. Account passwords stay off-camera in ignored `.emulator-data/demo-access.json`.

**0:00–0:15 — GitHub PR and author-linked commit.**
“I'm Het Jani. My CircuitSide work is the Firebase backend: authenticated invitations, access rules and safe shared edits. This commit links to my het1406 profile. Codex assisted implementation and testing, which we disclose in our usage log.”

**0:15–0:45 — Two apps, Firebase emulator mode visible.**
“On the owner account, I open Montréal shared weekend and choose Invite editor. On the second device, editor@circuitside.example joins with that code. I add Cafe to the Plan, then rename it. The owner sees the change through Firestore's live subscription.”

**0:45–1:05 — Owner changes editor to viewer; test terminal shows denial and conflict.**
“After the owner changes this account to viewer, editing is unavailable. Our direct-call test proves the backend also rejects viewer writes. Expired invitations are rejected, and incompatible simultaneous changes return a conflict rather than silently overwriting someone's work.”

**1:05–1:30 — Evidence and service matrix.**
“Thirteen unit and fixture tests and sixteen reported emulator tests pass. Auth, Firestore, Functions and Storage have emulator evidence. Notification-worker tests simulate FCM; they do not prove delivery. Live FCM, Remote Config, Analytics, Crashlytics and the exact submission APK still need their recorded checks. Rohan presents the Flutter experience and Featured AI Logic.”

**If the APK remains blocked:** replace the 0:15–0:45 device segment with: “The backend sequence passes with two authenticated SDK clients against Firebase emulators. The Flutter app is currently blocked by an older local Dart SDK. This terminal evidence is not a two-device screen demonstration.” Show `docs/evidence/jani-tests/emulator.txt`; do not narrate unobserved UI success.

## Owned live code change for the longer recording

In `functions/invite-policy.js`, change `24 * 60 * 60 * 1000` to `5 * 60 * 1000`. In `functions/test/invite-policy.test.js`, change the first test's title and expected duration to five minutes. Leave exact-expiry and reused-invite assertions unchanged. Run:

```sh
node --test functions/test/invite-policy.test.js
npm test --prefix functions
```

Explain that newly generated invitations use the new duration; existing stored expiration times are unchanged. Restore the demo edit afterward unless the team adopts and reviews the policy change. Personally review and rehearse the behavior before claiming understanding on camera.
