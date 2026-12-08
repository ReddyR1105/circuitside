import 'package:circuitside/app.dart';
import 'package:circuitside/plan.dart';
import 'package:circuitside/repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('demo opens a trip, previews a suggestion and saves it', (
    tester,
  ) async {
    final configuration = await SharedPreferences.getInstance();
    final repository = CircuitRepository(configuration);
    addTearDown(repository.dispose);
    await tester.pumpWidget(CircuitSide(repository: repository));
    await tester.tap(find.text('Open offline demo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Montréal race weekend'));
    await tester.pumpAndSettle();
    expect(find.text('Trip budget'), findsOneWidget);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Suggest'));
    await tester.pumpAndSettle();
    final preview = find.text('Preview').first;
    await tester.ensureVisible(preview);
    await tester.tap(preview);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(repository.trips.single.itinerary.length, 3);
    final reloaded = CircuitRepository(configuration);
    addTearDown(reloaded.dispose);
    expect(reloaded.trips.single.itinerary.length, 3);
  });

  test(
    'packing rejects normalized duplicates and preserves reloaded state',
    () async {
      final preferences = await SharedPreferences.getInstance();
      final repository = CircuitRepository(preferences);
      addTearDown(repository.dispose);
      await repository.startDemo();
      final trip = repository.trips.single;
      final first = {
        'id': 'first',
        'name': 'Ear protection',
        'assignee': '',
        'done': false,
      };
      await repository.editTrip(trip, Edit('packing', after: first));
      await expectLater(
        repository.editTrip(
          trip,
          Edit(
            'packing',
            after: {...first, 'id': 'second', 'name': ' EAR  PROTECTION '},
          ),
        ),
        throwsA(isA<PlanException>()),
      );
      await repository.editTrip(
        trip,
        Edit('packing', before: first, after: {...first, 'done': true}),
      );
      final reloaded = CircuitRepository(preferences);
      addTearDown(reloaded.dispose);
      expect(reloaded.trips.single.packing.single['done'], true);
    },
  );

  test(
    'viewer cannot alter protected itinerary and race sessions stay fixed',
    () {
      final trip = createPlan(
        'trip',
        {
          'name': 'Race trip',
          'city': 'Montréal',
          'zone': 'America/Toronto',
          'currency': 'CAD',
          'start': '2026-12-12',
          'end': '2026-12-13',
          'budget': 20000,
          'seedRace': true,
        },
        'owner',
        'Owner',
      );
      final viewerTrip = Trip(trip.id, {
        ...trip.data,
        'members': {
          ...trip.members,
          'viewer': {'name': 'Viewer', 'role': 'viewer'},
        },
      });
      final first = viewerTrip.itinerary.first;
      expect(
        () => applyEdit(viewerTrip, Edit('itinerary', before: first), 'viewer'),
        throwsA(isA<PlanException>()),
      );
      expect(
        () => applyEdit(viewerTrip, Edit('itinerary', before: first), 'owner'),
        throwsA(isA<PlanException>()),
      );
    },
  );

  test('independent item edits merge but competing fields require review', () {
    final trip = createPlan(
      'trip',
      {
        'name': 'Race trip',
        'city': 'Montréal',
        'zone': 'America/Toronto',
        'currency': 'CAD',
        'start': '2026-12-12',
        'end': '2026-12-13',
        'budget': 20000,
      },
      'owner',
      'Owner',
    );
    final item = event(
      id: 'museum',
      name: 'Museum',
      day: trip.start,
      start: 600,
      end: 660,
      category: 'Culture',
    );
    final original = applyEdit(trip, Edit('itinerary', after: item), 'owner');
    final changed = applyEdit(
      original,
      Edit('itinerary', before: item, after: {...item, 'name': 'Gallery'}),
      'owner',
    );
    final merged = applyEdit(
      changed,
      Edit('itinerary', before: item, after: {...item, 'cost': 800}),
      'owner',
    );
    expect(merged.itinerary.single['name'], 'Gallery');
    expect(merged.itinerary.single['cost'], 800);
    expect(
      () => applyEdit(
        changed,
        Edit('itinerary', before: item, after: {...item, 'name': 'Market'}),
        'owner',
      ),
      throwsA(isA<PlanException>()),
    );
  });
}
