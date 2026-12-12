# CircuitSide Android client

## Run the offline demo

Use Flutter 3.47.4, Dart 3.13.3, and a configured Android SDK.

```text
flutter pub get
flutter analyze
flutter test --reporter expanded
flutter run
```

Select **Open offline demo**, then open **Montréal race weekend**. The trip and profile are stored on that Android device. The travel catalog and race sessions are synthetic. Opening the app again retains saved changes.

1. In **Trip**, inspect or change the budget.
2. In **Plan**, add an activity around a locked race session. Try an overlapping activity and check the conflict message. Add two flexible activities and use the drag handles or the move controls. Use **Edit schedule** to change the scheduled time.
3. In **Discover**, search or filter the sample catalog. Optional budget filtering uses the trip’s remaining budget.
4. In **Lists**, add packing, mark an item packed, then add its equivalent with different capitalization or spacing. Create a checklist using the race-day template and try reset and restore.
5. In **Suggest**, choose a day and time window, preview an option, and save it. Reload the app and verify the event is still present.

## Firebase handoff

The Flutter client expects authenticated trip snapshots from `trips`, queried by `memberIds`, and private profiles at `users/{uid}`. The callable operations currently expected by the adapter are `createTrip`, `editTrip`, `makeInvite`, `joinTrip`, `changeMember`, and `discover`. Coordinate paths, response fields, authorization, and service behavior with Jani before grading the connected flows. The app sends the prior and revised item and a stable operation ID for collaborative mutations.

For an emulator build, provide the coordinated demo project ID and `--dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2` to `flutter run` on the Android emulator. The client expects Auth on 9099, Firestore on 8080, Functions on 5001, and Storage on 9199. Android cleartext access is enabled only in the debug manifest.

For a connected Android build, provide the project’s Android Firebase client configuration when building. The client reads `FIREBASE_PROJECT_ID`, `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_SENDER_ID`, and `FIREBASE_STORAGE_BUCKET` from Dart defines. Complete the native setup required by the Firebase integrations, including message registration and Crashlytics reporting, and verify the actual app on a connected device. Keep server credentials and signing keys private. The offline APK does not verify cloud operations.

For Android emulator builds, also pass an emulator-only Android-format API key: `AIza` followed by 35 `A` characters through `--dart-define=FIREBASE_API_KEY=...`. The backend branch helper `scripts/build-connected-demo.sh` constructs it and confines it to `demo-circuitside` with host `10.0.2.2`; never reuse that synthetic value for a live Firebase build.
