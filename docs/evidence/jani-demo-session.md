# Het Jani — local Firebase recording setup

The original setup started at the revision below. The Android verification used **10c6a62** as detailed under Build reproduction.

Initial checkout: clean `jani/1-firebase-contract`, PR #10 head `fcddd253a7cdfdce39cffbfd68d7e4e38047f705`. Fetch confirmed the same backend revision. No prior local changes were overwritten. The backend implementation originated in author-linked commit `d94363fa14ed9b806bc32fad62d7d50af6ed8e0a`.

## Backend reproduction

Available locally: Node 24.14.1; Java Temurin 25.0.4.1; Firebase CLI 15.36.0. Installed local Flutter 3.35.7 / Dart 3.9.2 is outside PATH and too old for project constraint ^3.13.3. Android devices emulator-5554 and emulator-5556 are running.

Executed from repo root:

```sh
npm ci --prefix functions
npm test --prefix functions
npm run test:integration --prefix functions
```

Actual: clean dependency installation succeeded (zero audit vulnerabilities), 13 unit/fixture tests passed, 16 reported integration tests passed (15 workflow subtests plus parent). Integration checks ran against the already-running Auth 9099, Firestore 8080, Functions 5001 and Storage 9199 emulators using project `demo-circuitside`. Existing emulator data was preserved. Emulator start command:

```sh
firebase emulators:start --project demo-circuitside --only auth,firestore,functions,storage
```

Executed seed from inside functions:

```sh
cd functions
GCLOUD_PROJECT=demo-circuitside \
FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9099 \
FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 \
node seed.js
```

Actual: seed succeeded. Trip `demo-montreal`, name Montréal shared weekend. Synthetic accounts owner@circuitside.example, editor@circuitside.example and viewer@circuitside.example were read from ignored `.emulator-data/demo-access.json`; passwords and unused codes were not printed or published. Reseeding rotates these synthetic passwords and creates new invites; use the local file's current values.

The Firestore Emulator UI returned HTTP 200 and a browser check confirmed the Montréal trip at `http://127.0.0.1:4000/firestore/default/data/trips/demo-montreal`. This establishes UI reachability, not an Android edit.

## Build reproduction

The local helper attempt failed dependency resolution because Dart 3.9.2 cannot satisfy ^3.13.3. Disk space was about 1.0–1.2 GiB, at that attempt. After freeing cache space, a temporary Flutter 3.47.4 / Dart 3.13.3 SDK allowed local analysis and tests. A remote build was started from commit `10c6a6221595d1809daf30e00f31130c718ec2c4` using the same helper and coordinated Flutter 3.47.4:

[GitHub Actions build](https://github.com/ReddyR1105/circuitside/actions/runs/48901598050).

```sh
emulatorKey=$(printf 'AIza%035d' 0 | tr '0' 'A')
flutter build apk --debug \
  --dart-define=FIREBASE_PROJECT_ID=demo-circuitside \
  "--dart-define=FIREBASE_API_KEY=$emulatorKey" \
  --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2 \
  --dart-define=FIREBASE_STORAGE_BUCKET=demo-circuitside.appspot.com
```

The synthetic key is constrained to this emulator build. The CI run succeeded using `sh scripts/build-connected-demo.sh`. The [downloadable artifact](https://github.com/ReddyR1105/circuitside/actions/runs/48901598050/artifacts/16584707302) expires. Local compilation with the original SDK failed. We installed the CI binary on this laptop and compared each installed base.apk with the downloaded file.

| Build | Source | Project | SHA-256 |
| --- | --- | --- | --- |
| Android debug on emulator-5554 and emulator-5556 | [10c6a6221595d1809daf30e00f31130c718ec2c4](https://github.com/ReddyR1105/circuitside/commit/10c6a6221595d1809daf30e00f31130c718ec2c4) | demo-circuitside | `7685172b222d8ef5520056c079e862fed2ad3c292222d7f6435df3b2ed8fbbd0` |

Local verification from the repo root with the compatible SDK on PATH and adb from Android platform-tools:

```sh
flutter pub get
flutter analyze
flutter test --reporter expanded
apk=.emulator-data/connected-apk/app/outputs/flutter-apk/app-debug.apk
shasum -a 256 "$apk"
for device in emulator-5554 emulator-5556; do
  adb -s "$device" install -r "$apk"
  adb -s "$device" shell 'sha256sum $(pm path com.circuitside.circuitside | cut -d: -f2)'
  adb -s "$device" shell am start -n com.circuitside.circuitside/.MainActivity
done
```

[Flutter](jani-tests/flutter.txt) reported no issues and 17 passing tests. [Backend unit and fixtures](jani-tests/unit.txt) passed 13/13. [Integration](jani-tests/emulator.txt) passed 16/16 including its parent. The permission errors are expected negative checks. One reinstall on 5556 was interrupted during resource pressure. Both installed hashes subsequently matched and both apps ran.

## Android and emulator results

1. Sign in privately as the [owner](android-demo/auth.png) on 5554 and editor on 5556. Open Montréal shared weekend → Lists → Add packing item. Save **Ear protection**. Expected a durable unchecked row. Observed [0 of 1 packed](android-demo/owner.png) on reopening and [done false at version 2](android-demo/packing.png) under `trips/demo-montreal/packing/dec9757cef28deea34be`.
2. Owner creates an editor invitation. On the second phone choose Join, enter the code privately and Continue. Open Lists and check the item. Expected live propagation. [Editor](android-demo/editor.png) and [owner](android-demo/synced.png) both displayed 1 of 1 without a manual refresh. [The same Firestore record](android-demo/packing-latest.png) had done true at version 4. Operation receipts identified demo-owner at v2 and demo-editor at v4.
3. Use the authenticated owner callable `changeMember` with id demo-montreal, member demo-editor and role viewer. Expected read-only access. [Android disabled the checkbox](android-demo/viewer.png). Using the second account's Auth emulator token, send `editTrip` with section packing, the current item as before, done false as the only change in after, and a fresh UUID opId. Received PERMISSION_DENIED. Restore role editor. Item stayed checked. [Functions log](android-demo/editTrip.png) shows invocation and Auth verification. The denial result came from the callable response. [Suite log](android-demo/editTrip-suite.png) is separate.
4. Run `adb -s emulator-5554 shell am force-stop com.circuitside.circuitside`, start the activity again and reopen Montréal → Lists. Expected a retained session and durable edit. Observed no login prompt and 1 of 1 packed.
5. In the integration suite, two authenticated clients edit independent fields, then compete on one field. Independent changes merged and conflicting edits were rejected. The suite also verified expired and reused invites, one successful simultaneous join, idempotent retries, reconnect, itinerary listeners, nested writes and Storage restrictions. These are SDK checks. Android screen verification covered packing. Discovery returned a labeled fixture.

## Integration decision

Main at `35a5849e41c046e51df57070dc313e6981746e02` already contains PR #9 and is an ancestor of PR #10. No reconciliation commit or history rewrite was needed. The Flutter adapter and backend agree on createTrip, makeInvite, joinTrip, editTrip, changeMember and discover. The trip membership query uses memberIds. Owner/editor mutations go through callables and direct client trip writes are restricted. The itinerary export uses `trips/{id}/itinerary.json`. Ready for Rohan's emulator review. Cloud submission remains open.

## Real project access

Read-only `firebase projects:list --json` did not list `circuitside-rgg-261208`. `firebase apps:list ANDROID --project circuitside-rgg-261208 --json` returned HTTP 403, PERMISSION_DENIED, “The caller does not have permission.” The project owner must grant the signed-in Firebase account access. Production service configuration, deployment and billing status cannot be determined with this access level. No live configuration, deployment or billing changes were attempted.

Auth/Firestore/Functions/Storage results here are emulator evidence. FCM sender tests are fixtures, with real sends disabled in emulators. Live FCM arrival, Remote Config activation, Analytics console events, Crashlytics reports, and live Auth/Firestore/Functions/Storage verification remain unverified. See `docs/firebase/service-verification.md` for the per-service checks.
