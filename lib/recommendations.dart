import 'dart:math';

import 'plan.dart';

class Activity {
  const Activity({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.cost,
    required this.duration,
    required this.transfer,
    this.open = 540,
    this.close = 1200,
    this.verified = true,
    this.source = 'Sample catalog',
  });

  factory Activity.fromJson(Record data) => Activity(
    id: data['id'] as String,
    name: data['name'] as String,
    category: data['category'] as String,
    description: data['description'] as String,
    cost: data['cost'] as int,
    duration: data['duration'] as int,
    transfer: data['transfer'] as int?,
    open: data['open'] as int? ?? 540,
    close: data['close'] as int? ?? 1200,
    verified: data['verified'] == true,
    source: data['source'] as String? ?? 'External listing',
  );

  final String id, name, category, description, source;
  final int cost, duration, open, close;
  final int? transfer;
  final bool verified;
}

List<Activity> sampleActivities(String city) => [
  Activity(
    id: 'museum',
    name: 'Motorsport exhibit',
    category: 'Motorsport',
    description: 'A sample retro racing exhibit in $city.',
    cost: 2000,
    duration: 60,
    transfer: 20,
  ),
  const Activity(
    id: 'market',
    name: 'City market',
    category: 'Food',
    description: 'Browse local food stalls and stop for a coffee.',
    cost: 1200,
    duration: 45,
    transfer: 15,
    open: 480,
    close: 1050,
  ),
  const Activity(
    id: 'gallery',
    name: 'Design gallery',
    category: 'Culture',
    description: 'An indoor stop with a flexible visit length.',
    cost: 1600,
    duration: 75,
    transfer: 15,
    open: 600,
  ),
  const Activity(
    id: 'walk',
    name: 'Waterfront walk',
    category: 'Outdoors',
    description: 'A low-cost way to see the city between race sessions.',
    cost: 0,
    duration: 40,
    transfer: 20,
    open: 420,
  ),
  const Activity(
    id: 'shuttle',
    name: 'Circuit shuttle',
    category: 'Travel',
    description: 'Service hours need confirmation before using this option.',
    cost: 900,
    duration: 35,
    transfer: null,
    verified: false,
  ),
];

class Suggestion {
  const Suggestion(this.activity, this.start, this.score, this.preference);

  final Activity activity;
  final int start;
  final double score, preference;
  int get end => start + activity.duration;

  Record toEvent(String day) => event(
    id: newId(),
    name: activity.name,
    day: day,
    start: start,
    end: end,
    category: activity.category,
    cost: activity.cost,
    transfer: activity.transfer ?? 0,
  );
}

class Ranking {
  const Ranking(this.choices, this.excluded);
  final List<Suggestion> choices;
  final Map<String, String> excluded;
}

class RecommendationInput {
  const RecommendationInput({
    required this.windowStart,
    required this.windowEnd,
    required this.remaining,
    required this.activities,
    this.existing = const [],
    this.preferences = const [],
    this.minimumTransfer = 0,
  });

  final int windowStart, windowEnd, remaining, minimumTransfer;
  final List<Activity> activities;
  final List<Record> existing;
  final List<Set<String>> preferences;
}

double preferenceFit(Activity activity, RecommendationInput input) =>
    input.preferences.isEmpty
    ? 0.5
    : input.preferences
              .where((choices) => choices.contains(activity.category))
              .length /
          input.preferences.length;

Ranking rankActivities(RecommendationInput input) {
  final choices = <Suggestion>[];
  final excluded = <String, String>{};
  final window = input.windowEnd - input.windowStart;
  if (window <= 0) return const Ranking([], {});
  for (final activity in input.activities) {
    final transfer = activity.transfer;
    if (!activity.verified || transfer == null) {
      excluded[activity.name] = 'Confirm opening hours or travel time.';
      continue;
    }
    if (activity.cost > input.remaining) {
      excluded[activity.name] = 'Over the remaining budget.';
      continue;
    }
    final buffer = max(transfer, input.minimumTransfer);
    final normalized = buffer == transfer
        ? activity
        : Activity(
            id: activity.id,
            name: activity.name,
            category: activity.category,
            description: activity.description,
            cost: activity.cost,
            duration: activity.duration,
            transfer: buffer,
            open: activity.open,
            close: activity.close,
            source: activity.source,
          );
    var time = max(input.windowStart + buffer, activity.open);
    final entries = [...input.existing]
      ..sort((a, b) => (a['start'] as int).compareTo(b['start'] as int));
    for (final entry in entries) {
      final start = (entry['start'] as int) - (entry['transfer'] as int);
      final end = (entry['end'] as int) + (entry['transfer'] as int);
      if (time - buffer < end && time + activity.duration + buffer > start) {
        time = end + buffer;
      }
    }
    final end = time + activity.duration;
    if (end > activity.close || end + buffer > input.windowEnd) {
      excluded[activity.name] = 'No open slot with enough travel time.';
      continue;
    }
    final preference = preferenceFit(activity, input);
    final cost = input.remaining == 0
        ? 1.0
        : ((input.remaining - activity.cost) / input.remaining).clamp(0.0, 1.0);
    final slack = ((window - activity.duration - buffer * 2) / window).clamp(
      0.0,
      1.0,
    );
    final transit = (1 - (buffer * 2) / window).clamp(0.0, 1.0);
    choices.add(
      Suggestion(
        normalized,
        time,
        0.40 * preference + 0.25 * cost + 0.20 * slack + 0.15 * transit,
        preference,
      ),
    );
  }
  choices.sort((a, b) {
    final score = b.score.compareTo(a.score);
    return score == 0 ? a.activity.id.compareTo(b.activity.id) : score;
  });
  return Ranking(choices.take(3).toList(), excluded);
}

List<Suggestion> budgetBaseline(RecommendationInput input) {
  final window = input.windowEnd - input.windowStart;
  final candidates =
      input.activities
          .where(
            (activity) =>
                activity.cost <= input.remaining && activity.duration <= window,
          )
          .toList()
        ..sort((a, b) {
          final cost = a.cost.compareTo(b.cost);
          return cost == 0 ? a.id.compareTo(b.id) : cost;
        });
  return candidates
      .take(3)
      .map(
        (activity) => Suggestion(
          activity,
          max(input.windowStart, activity.open),
          0,
          preferenceFit(activity, input),
        ),
      )
      .toList();
}
