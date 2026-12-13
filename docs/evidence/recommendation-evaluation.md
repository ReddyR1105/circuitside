# Recommendation evaluation

The Flutter recommender filters by remaining budget, opening hours, known travel times, and calendar conflicts. It then scores eligible activities on preference, cost, time slack, and travel. The comparison baseline sorts by cost and a stable ID after basic budget and duration filtering. The baseline starts at the later of the window opening or the activity opening and does not check conflicts, availability, or travel buffers.

Ranking runs in Flutter using the sample catalog, the active trip constraints and the preferences available to the app. The ranker sends no prompt or itinerary to an external model. Connected user profiles and group trips still use their Firebase access controls. The Spark build logs the create, preview and save event names without attaching the itinerary or preference values as event parameters. The evaluation uses synthetic fixtures.

Run the 12 synthetic Montréal fixtures and the metrics calculation with:

```text
flutter test test/recommendations_test.dart --reporter expanded
```

Results recorded on December 8, 2026 for the top result emitted in each fixture:

| Metric | Weighted recommender | Time-and-budget baseline |
| --- | ---: | ---: |
| Cases with a suggestion | 8 / 12 | 11 / 12 |
| Feasible suggestions | 8 / 8 | 8 / 11 |
| Budget compliance | 8 / 8 | 11 / 11 |
| Mean preference fit among emitted suggestions | 0.63 | 0.41 |
| Schedule or transit conflicts | 0 | 1 |

In the missing-transit fixture, the weighted recommender declines to suggest either activity. The UI lists why candidates were excluded and prompts the traveler to confirm details or review discovery. The baseline emits an option with missing travel information. The weighted recommender also has a limitation: it excludes activities with unknown transit even when a traveler could independently validate a short journey. The app uses labeled sample activities for recommendations and currently does not infer travel times. These metrics describe the fixture set.
