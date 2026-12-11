import 'package:circuitside/plan.dart';
import 'package:circuitside/recommendations.dart';
import 'package:flutter_test/flutter_test.dart';

Activity candidate({
  String id = 'A',
  String category = 'Motorsport',
  int cost = 3000,
  int duration = 60,
  int? travel = 15,
  int open = 750,
  int close = 900,
  bool verified = true,
}) => Activity(
  id: id,
  name: id,
  category: category,
  description: 'Synthetic Montréal fixture',
  cost: cost,
  duration: duration,
  transfer: travel,
  open: open,
  close: close,
  verified: verified,
);

final a = candidate();
final b = candidate(
  id: 'B',
  category: 'Food',
  cost: 1500,
  duration: 45,
  travel: 10,
);

RecommendationInput input({
  List<Activity>? candidates,
  int budget = 6000,
  List<Set<String>> preferences = const [],
  List<Record> scheduled = const [],
}) => RecommendationInput(
  windowStart: 720,
  windowEnd: 900,
  remaining: budget,
  activities: candidates ?? [a, b],
  preferences: preferences,
  existing: scheduled,
);

void main() {
  final race = event(
    id: 'race',
    name: 'Fixed session',
    day: '2026-12-12',
    start: 735,
    end: 780,
    category: 'Motorsport',
    locked: true,
  );
  final scenarios = [
    (
      label: '01 preference outweighs price',
      data: input(
        preferences: [
          {'Motorsport'},
        ],
      ),
      first: 'A',
      excludes: <String>[],
    ),
    (
      label: '02 remaining budget is CAD 20',
      data: input(budget: 2000),
      first: 'B',
      excludes: ['A'],
    ),
    (
      label: '03 A is closed at the proposed time',
      data: input(candidates: [candidate(close: 755), b]),
      first: 'B',
      excludes: ['A'],
    ),
    (
      label: '04 A hours are unknown',
      data: input(candidates: [candidate(verified: false), b]),
      first: 'B',
      excludes: ['A'],
    ),
    (
      label: '05 A cannot return before the fixed anchor',
      data: input(candidates: [candidate(open: 825, travel: 20), b]),
      first: 'B',
      excludes: ['A'],
    ),
    (
      label: '06 A arrives at exactly 15:00',
      data: input(
        candidates: [candidate(open: 820, travel: 20), b],
        preferences: [
          {'Motorsport'},
        ],
      ),
      first: 'A',
      excludes: <String>[],
    ),
    (
      label: '07 preferences are evenly split',
      data: input(
        preferences: [
          {'Motorsport'},
          {'Food'},
        ],
      ),
      first: 'B',
      excludes: <String>[],
    ),
    (
      label: '08 no spending budget',
      data: input(budget: 0),
      first: null,
      excludes: ['A', 'B'],
    ),
    (
      label: '09 transit times are missing',
      data: input(
        candidates: [
          candidate(travel: null),
          candidate(id: 'B', travel: null),
        ],
      ),
      first: null,
      excludes: ['A', 'B'],
    ),
    (
      label: '10 activity metadata is stale',
      data: input(
        candidates: [
          candidate(verified: false),
          candidate(id: 'B', verified: false),
        ],
      ),
      first: null,
      excludes: ['A', 'B'],
    ),
    (
      label: '11 reserved race rules out both fixed appointment windows',
      data: input(
        candidates: [
          candidate(close: 810),
          candidate(id: 'B', duration: 45, travel: 10, close: 795),
        ],
        scheduled: [race],
      ),
      first: null,
      excludes: ['A', 'B'],
    ),
    (
      label: '12 ties are stable regardless of catalog order',
      data: input(
        candidates: [
          candidate(id: 'B'),
          a,
        ],
      ),
      first: 'A',
      excludes: <String>[],
    ),
  ];

  for (final scenario in scenarios) {
    test(scenario.label, () {
      final actual = rankActivities(scenario.data);
      expect(actual.choices.firstOrNull?.activity.id, scenario.first);
      expect(actual.excluded.keys, containsAll(scenario.excludes));
      final comparison = budgetBaseline(scenario.data);
      expect(
        comparison.every(
          (entry) => entry.activity.cost <= scenario.data.remaining,
        ),
        true,
      );
      if (scenario.label.startsWith('01')) {
        expect(comparison.first.activity.id, 'B');
      } else if (scenario.label.startsWith('04')) {
        expect(comparison.any((entry) => !entry.activity.verified), true);
      }
    });
  }

  test('records ranked and baseline metrics over the same fixture cases', () {
    void report(
      String name,
      List<Suggestion> Function(RecommendationInput) ranker,
    ) {
      var results = 0,
          feasible = 0,
          affordable = 0,
          conflicts = 0,
          coverage = 0;
      var preference = 0.0;
      for (final scenario in scenarios) {
        final data = scenario.data;
        final candidate = ranker(data).firstOrNull;
        if (candidate == null) continue;
        results++;
        coverage++;
        final activity = candidate.activity;
        final travel = activity.transfer ?? 0;
        final clash = data.existing.any(
          (item) =>
              candidate.start - travel <
                  (item['end'] as int) + (item['transfer'] as int) &&
              candidate.end + travel >
                  (item['start'] as int) - (item['transfer'] as int),
        );
        if (clash) conflicts++;
        if (activity.cost <= data.remaining) affordable++;
        if (activity.verified &&
            activity.transfer != null &&
            !clash &&
            candidate.start - travel >= data.windowStart &&
            candidate.end + travel <= data.windowEnd &&
            candidate.start >= activity.open &&
            candidate.end <= activity.close) {
          feasible++;
        }
        preference += candidate.preference;
      }
      // Printed to the test log for direct reproduction of the evaluation table.
      // ignore: avoid_print
      print(
        '$name coverage=$coverage/${scenarios.length} feasible=$feasible/$results affordable=$affordable/$results preference=${(preference / results).toStringAsFixed(2)} conflicts=$conflicts',
      );
      if (name == 'ranked') expect(feasible, results);
    }

    report('ranked', (data) => rankActivities(data).choices);
    report('baseline', budgetBaseline);
  });
}
