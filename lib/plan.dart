import 'dart:convert';
import 'dart:math';

import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

typedef Record = Map<String, dynamic>;

final _random = Random.secure();
final _knownZones = _initializeZones();

Set<String> _initializeZones() {
  timezone_data.initializeTimeZones();
  return timezone.timeZoneDatabase.locations.keys.toSet();
}

String newId() =>
    List.generate(20, (_) => _random.nextInt(16).toRadixString(16)).join();

String dateKey(DateTime date) => date.toIso8601String().split('T').first;

String clockLabel(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

String money(int cents, String currency) =>
    '$currency ${(cents / 100).toStringAsFixed(2)}';

Record record(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : {};

List<Record> records(Object? value) =>
    value is List ? value.map(record).toList() : [];

bool sameValue(Object? first, Object? second) {
  if (first is Map && second is Map) {
    return first.length == second.length &&
        first.keys.every(
          (key) =>
              second.containsKey(key) && sameValue(first[key], second[key]),
        );
  }
  if (first is List && second is List) {
    return first.length == second.length &&
        List.generate(
          first.length,
          (index) => index,
        ).every((index) => sameValue(first[index], second[index]));
  }
  return first == second;
}

class PlanException implements Exception {
  const PlanException(this.message);
  final String message;

  @override
  String toString() => message;
}

const categories = ['Motorsport', 'Food', 'Culture', 'Outdoors', 'Travel'];

class Trip {
  Trip(this.id, Record source) : data = record(jsonDecode(jsonEncode(source)));

  final String id;
  final Record data;

  String get name => data['name'] as String;
  String get city => data['city'] as String;
  String get zone => data['zone'] as String;
  String get currency => data['currency'] as String;
  String get start => data['start'] as String;
  String get end => data['end'] as String;
  int get budget => data['budget'] as int;
  int get version => data['version'] as int;
  Map<String, dynamic> get members => record(data['members']);
  List<Record> get itinerary => records(data['itinerary']);
  List<Record> get packing => records(data['packing']);
  List<Record> get checklists => records(data['checklists']);
  List<String> get days => [
    for (
      var date = DateTime.parse(start);
      !date.isAfter(DateTime.parse(end));
      date = DateTime(date.year, date.month, date.day + 1)
    )
      dateKey(date),
  ];
  int get spent =>
      itinerary.fold(0, (sum, item) => sum + (item['cost'] as int));

  String role(String uid) => record(members[uid])['role'] as String? ?? 'none';
  bool editable(String uid) => ['owner', 'editor'].contains(role(uid));
}

class TripDraft {
  const TripDraft({
    required this.name,
    required this.city,
    required this.zone,
    required this.currency,
    required this.start,
    required this.end,
    required this.budget,
    this.seedRace = false,
  });

  final String name, city, zone, currency, start, end;
  final int budget;
  final bool seedRace;

  Record toJson() => {
    'name': name,
    'city': city,
    'zone': zone,
    'currency': currency,
    'start': start,
    'end': end,
    'budget': budget,
    'seedRace': seedRace,
  };
}

Trip createPlan(String id, Record draft, String owner, String name) {
  final start = checkedDate(draft['start']);
  final end = checkedDate(draft['end']);
  final days = DateTime.parse('${end}T00:00:00Z')
      .difference(DateTime.parse('${start}T00:00:00Z'))
      .inDays;
  if (days < 0 || days > 13) {
    throw const PlanException('Choose a trip of 1 to 14 days.');
  }
  final zone = checkedText(draft['zone'], 'Time zone', 50);
  if (!_knownZones.contains(zone)) {
    throw const PlanException('Use an IANA time zone such as America/Toronto.');
  }
  final currency = checkedText(draft['currency'], 'Currency', 3);
  if (!RegExp(r'^[A-Z]{3}$').hasMatch(currency)) {
    throw const PlanException('Choose a three-letter currency.');
  }
  final sample = draft['seedRace'] == true;
  return Trip(id, {
    'name': checkedText(draft['name'], 'Trip name', 80),
    'city': checkedText(draft['city'], 'Destination', 60),
    'zone': zone,
    'currency': currency,
    'start': start,
    'end': end,
    'budget': checkedInt(draft['budget'], 'Budget', 0, 100000000),
    'members': {
      owner: {'name': name, 'role': 'owner'},
    },
    'version': 1,
    'itinerary': sample
        ? [
            event(
              id: 'race-practice',
              name: 'Practice · sample',
              day: start,
              start: 780,
              end: 840,
              category: 'Motorsport',
              locked: true,
            ),
            event(
              id: 'race-main',
              name: 'Grand Prix · sample',
              day: end,
              start: 840,
              end: 960,
              category: 'Motorsport',
              locked: true,
            ),
          ]
        : [],
    'packing': [],
    'checklists': [],
  });
}

Record event({
  required String id,
  required String name,
  required String day,
  required int start,
  required int end,
  required String category,
  int cost = 0,
  int transfer = 0,
  bool locked = false,
}) => {
  'id': id,
  'name': name,
  'day': day,
  'start': start,
  'end': end,
  'category': category,
  'cost': cost,
  'transfer': transfer,
  'locked': locked,
};

String checkedText(Object? value, String label, int max) {
  if (value is! String || value.trim().isEmpty || value.trim().length > max) {
    throw PlanException('$label must contain 1–$max characters.');
  }
  return value.trim();
}

int checkedInt(Object? value, String label, int min, int max) {
  if (value is! int || value < min || value > max) {
    throw PlanException('$label must be between $min and $max.');
  }
  return value;
}

String checkedDate(Object? value) {
  final date = value is String ? DateTime.tryParse(value) : null;
  if (date == null || dateKey(date) != value) {
    throw const PlanException('Enter a date in YYYY-MM-DD format.');
  }
  return value as String;
}

List<Record> scheduledEvents(Trip trip, String day) =>
    trip.itinerary.where((item) => item['day'] == day).toList()..sort(
      (first, second) =>
          (first['start'] as int).compareTo(second['start'] as int),
    );

void verifyEvent(Trip trip, Record proposed, List<Record> entries) {
  checkedText(proposed['name'], 'Activity name', 80);
  if (!trip.days.contains(checkedDate(proposed['day']))) {
    throw const PlanException('Choose a date within this trip.');
  }
  if (!categories.contains(proposed['category']) ||
      proposed['locked'] is! bool) {
    throw const PlanException('Choose a supported activity category.');
  }
  final start = checkedInt(proposed['start'], 'Start', 0, 1439);
  final end = checkedInt(proposed['end'], 'End', 1, 1440);
  final transfer = checkedInt(proposed['transfer'], 'Travel buffer', 0, 180);
  checkedInt(proposed['cost'], 'Cost', 0, 100000000);
  if (end <= start || start < transfer || end + transfer > 1440) {
    throw const PlanException(
      'The activity and travel must fit within one day.',
    );
  }
  for (final other in entries) {
    if (other['id'] == proposed['id'] || other['day'] != proposed['day']) {
      continue;
    }
    final buffer = other['transfer'] as int;
    if (start - transfer < (other['end'] as int) + buffer &&
        end + transfer > (other['start'] as int) - buffer) {
      throw PlanException(
        'This time conflicts with ${other['name']} or its travel buffer.',
      );
    }
  }
}

String normalizedItem(String name) =>
    name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

class Edit {
  Edit(this.section, {this.before, this.after, String? opId})
    : opId = opId ?? newId();

  final String section, opId;
  final Object? before, after;

  Record toJson() => {
    'section': section,
    'before': before,
    'after': after,
    'opId': opId,
  };
}

Trip applyEdit(Trip trip, Edit edit, String uid) {
  if (!trip.editable(uid)) {
    throw const PlanException('Your trip role allows viewing only.');
  }
  final next = {...trip.data, 'version': trip.version + 1};
  if (edit.section == 'budget') {
    if (edit.before != trip.budget && edit.after != trip.budget) {
      throw const PlanException('The budget changed on another device.');
    }
    next['budget'] = checkedInt(edit.after, 'Budget', 0, 100000000);
    return Trip(trip.id, next);
  }
  if (edit.section == 'order') {
    final prior = (edit.before as List).cast<String>();
    final order = (edit.after as List).cast<String>();
    final items = trip.itinerary;
    if (prior.length != order.length ||
        order.toSet().length != order.length ||
        !prior.toSet().containsAll(order)) {
      throw const PlanException('Only flexible items can be reordered.');
    }
    final selected = items
        .where((entry) => prior.contains(entry['id']))
        .toList();
    if (selected.any((entry) => entry['locked'] == true) ||
        selected.map((entry) => entry['day']).toSet().length > 1 ||
        !sameValue(selected.map((entry) => entry['id']).toList(), prior)) {
      throw const PlanException(
        'The order changed. Refresh and move the item again.',
      );
    }
    final byId = {for (final item in selected) item['id']: item};
    var position = 0;
    next['itinerary'] = [
      for (final item in items)
        prior.contains(item['id']) ? byId[order[position++]]! : item,
    ];
    return Trip(trip.id, next);
  }
  if (!['itinerary', 'packing', 'checklists'].contains(edit.section)) {
    throw const PlanException('This trip edit is unavailable.');
  }
  final list = records(next[edit.section]);
  final before = record(edit.before);
  final after = record(edit.after);
  final id = checkedText(after['id'] ?? before['id'], 'Item ID', 48);
  final index = list.indexWhere((entry) => entry['id'] == id);
  final latest = index == -1 ? null : list[index];
  if (latest?['locked'] == true || after['locked'] == true) {
    throw const PlanException('Race sessions are locked.');
  }
  if (after.isEmpty) {
    if (latest != null && !sameValue(latest, before)) {
      throw const PlanException('The item changed. Review it before deleting.');
    }
    if (index >= 0) list.removeAt(index);
  } else {
    if (before.isNotEmpty && latest == null) {
      throw const PlanException('This item was removed on another device.');
    }
    if (before.isEmpty && latest != null && !sameValue(latest, after)) {
      throw const PlanException('An item already uses this ID.');
    }
    if (latest == null && list.length >= 75) {
      throw const PlanException('This list has reached its item limit.');
    }
    final merged = {...?latest, ...after};
    if (before.isNotEmpty && latest != null) {
      for (final field in after.keys) {
        if (sameValue(before[field], after[field])) {
          merged[field] = latest[field];
        } else if (!sameValue(latest[field], before[field]) &&
            !sameValue(latest[field], after[field])) {
          throw const PlanException(
            'This item changed on another device. Review its latest values.',
          );
        }
      }
    }
    checkedText(merged['name'], 'Item name', 80);
    if (edit.section == 'itinerary') {
      verifyEvent(trip, merged, list);
    } else if (edit.section == 'packing') {
      if (merged['done'] is! bool ||
          !_validAssignee(trip, merged['assignee'])) {
        throw const PlanException(
          'Assign packing only to current trip members.',
        );
      }
      if (list.any(
        (item) =>
            item['id'] != id &&
            normalizedItem(item['name'] as String) ==
                normalizedItem(merged['name'] as String),
      )) {
        throw const PlanException(
          'An item with that name is already on the packing list.',
        );
      }
    } else {
      final tasks = records(merged['tasks']);
      final snapshot = records(merged['snapshot']);
      if (tasks.length > 25 || snapshot.length > 25) {
        throw const PlanException('A checklist supports up to 25 tasks.');
      }
      for (final task in [...tasks, ...snapshot]) {
        checkedText(task['name'], 'Task name', 80);
        if (task['done'] is! bool || !_validAssignee(trip, task['assignee'])) {
          throw const PlanException(
            'Assign tasks only to current trip members.',
          );
        }
      }
    }
    if (index < 0) {
      list.add(merged);
    } else {
      list[index] = merged;
    }
  }
  next[edit.section] = list;
  return Trip(trip.id, next);
}

bool _validAssignee(Trip trip, Object? id) =>
    id == '' || (id is String && trip.members.containsKey(id));
