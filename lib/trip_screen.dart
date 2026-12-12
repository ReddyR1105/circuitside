import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';

import 'forms.dart';
import 'list_screen.dart';
import 'plan.dart';
import 'recommendations.dart';
import 'repository.dart';
import 'theme.dart';

class TripScreen extends StatefulWidget {
  const TripScreen({super.key, required this.repository, required this.id});
  final CircuitRepository repository;
  final String id;
  @override
  State<TripScreen> createState() => _TripScreenState();
}

class _TripScreenState extends State<TripScreen> {
  int tab = 0;
  String? selectedDay;
  bool updating = false;
  String? lastError;
  CircuitRepository get repository => widget.repository;

  Future<void> run(Future<void> Function() action, {String? success}) async {
    if (updating) return;
    setState(() {
      updating = true;
      lastError = null;
    });
    try {
      await action();
      if (mounted && success != null) tell(context, success);
    } catch (error) {
      if (mounted) {
        setState(() => lastError = error.toString());
        tell(context, error.toString());
      }
    } finally {
      if (mounted) setState(() => updating = false);
    }
  }

  Future<void> edit(Trip trip, Edit change) =>
      run(() => repository.editTrip(trip, change), success: 'Saved');

  void chooseDay(String day) => setState(() => selectedDay = day);

  Future<void> activityForm(
    Trip trip,
    String day, {
    Record? current,
    Activity? activity,
  }) async {
    final value = await Navigator.of(context).push<Record>(
      MaterialPageRoute(
        builder: (_) => _EventEditor(
          trip: trip,
          day: day,
          current: current,
          activity: activity,
        ),
      ),
    );
    if (!mounted || value == null) return;
    await edit(trip, Edit('itinerary', before: current, after: value));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: repository,
    builder: (context, _) {
      final matches = repository.trips.where((trip) => trip.id == widget.id);
      if (matches.isEmpty) {
        return Scaffold(
          appBar: AppBar(title: const Text('Race weekend')),
          body: const Center(child: Text('This trip is unavailable.')),
        );
      }
      final trip = matches.first;
      final day = trip.days.contains(selectedDay)
          ? selectedDay!
          : trip.days.first;
      final canEdit = trip.editable(repository.uid ?? '') && !updating;
      final body = switch (tab) {
        0 => _Overview(
          repository: repository,
          trip: trip,
          editable: canEdit,
          run: run,
          edit: (change) => edit(trip, change),
          navigate: (index) => setState(() => tab = index),
        ),
        1 => _Itinerary(
          trip: trip,
          day: day,
          editable: canEdit,
          onDay: chooseDay,
          update: (change) => edit(trip, change),
          open: (item) => activityForm(trip, day, current: item),
        ),
        2 => _Discovery(
          repository: repository,
          trip: trip,
          editable: canEdit,
          onAdd: (activity) => activityForm(trip, day, activity: activity),
        ),
        3 => TripLists(
          trip: trip,
          repository: repository,
          editable: canEdit,
          update: (change) => edit(trip, change),
          run: run,
        ),
        _ => _Suggestions(
          trip: trip,
          day: day,
          onDay: chooseDay,
          repository: repository,
          editable: canEdit,
          onAdd: (suggestion) async {
            await run(() async {
              await repository.editTrip(
                trip,
                Edit('itinerary', after: suggestion.toEvent(day)),
              );
              await repository.track('suggestion_saved');
            }, success: 'Saved');
          },
        ),
      };
      return Scaffold(
        appBar: AppBar(title: Text(trip.name, overflow: TextOverflow.ellipsis)),
        body: Column(
          children: [
            if (repository.cached ||
                repository.syncError != null ||
                lastError != null)
              Material(
                color: const Color(0xfff8e0df),
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.info_outline, color: teamRed),
                  title: Text(
                    lastError ?? repository.syncError ?? 'Showing the last synced trip. Connect to save changes.',
                  ),
                  trailing: lastError == null
                      ? null
                      : IconButton(
                          tooltip: 'Dismiss message',
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => lastError = null),
                        ),
                ),
              ),
            if (updating) const LinearProgressIndicator(),
            Expanded(child: body),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (index) => setState(() => tab = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              label: 'Trip',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              label: 'Plan',
            ),
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              label: 'Discover',
            ),
            NavigationDestination(
              icon: Icon(Icons.checklist_rounded),
              label: 'Lists',
            ),
            NavigationDestination(
              icon: Icon(Icons.auto_awesome_outlined),
              label: 'Suggest',
            ),
          ],
        ),
      );
    },
  );
}

class _Overview extends StatelessWidget {
  const _Overview({
    required this.repository,
    required this.trip,
    required this.editable,
    required this.edit,
    required this.run,
    required this.navigate,
  });
  final CircuitRepository repository;
  final Trip trip;
  final bool editable;
  final Future<void> Function(Edit) edit;
  final TripAction run;
  final void Function(int) navigate;

  Future<void> invite(BuildContext context, String role) => run(() async {
    final code = await repository.makeInvite(trip, role);
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$role invitation'),
        content: SelectableText(code),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: code));
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('Copy code'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  });

  @override
  Widget build(BuildContext context) {
    final owner = trip.role(repository.uid ?? '') == 'owner';
    final remaining = trip.budget - trip.spent;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        RaceHero(
          tag: trip.city.toUpperCase(),
          title: trip.name,
          detail: '${trip.start} – ${trip.end}\n${trip.zone}',
        ),
        const SizedBox(height: 14),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Trip budget',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  if (editable)
                    IconButton(
                      tooltip: 'Edit budget',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () async {
                        final value = await askText(
                          context,
                          'Edit trip budget',
                          trip.currency,
                          initial: (trip.budget / 100).toStringAsFixed(2),
                        );
                        if (!context.mounted || value == null) return;
                        try {
                          await edit(
                            Edit(
                              'budget',
                              before: trip.budget,
                              after: parseAmount(value),
                            ),
                          );
                        } catch (error) {
                          if (context.mounted) tell(context, error.toString());
                        }
                      },
                    ),
                ],
              ),
              Text(
                money(trip.spent, trip.currency),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Text(
                'Planned of ${money(trip.budget, trip.currency)}',
                style: const TextStyle(color: muted),
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: trip.budget == 0
                    ? (trip.spent == 0 ? 0 : 1)
                    : min(1, trip.spent / trip.budget),
              ),
              const SizedBox(height: 8),
              Text(
                remaining < 0
                    ? '${money(-remaining, trip.currency)} over budget'
                    : '${money(remaining, trip.currency)} remaining',
                style: TextStyle(color: remaining < 0 ? teamRed : muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 13),
        Row(
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                icon: const Icon(Icons.calendar_month_outlined),
                onPressed: () => navigate(1),
                label: const Text('Open plan'),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.auto_awesome_outlined),
                onPressed: () => navigate(4),
                label: const Text('Suggest'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 13),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Travelers', style: Theme.of(context).textTheme.titleLarge),
              for (final member in trip.members.entries)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: const Icon(Icons.person_outline),
                  title: Text(record(member.value)['name'] as String),
                  subtitle: Text(record(member.value)['role'] as String),
                  trailing: owner && editable && member.key != repository.uid
                      ? PopupMenuButton<String>(
                          tooltip: 'Change trip access',
                          onSelected: (value) => run(
                            () => repository.changeMember(
                              trip,
                              member.key,
                              value == 'remove' ? null : value,
                            ),
                            success: 'Trip access updated.',
                          ),
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'viewer',
                              child: Text('Make viewer'),
                            ),
                            PopupMenuItem(
                              value: 'editor',
                              child: Text('Make editor'),
                            ),
                            PopupMenuItem(
                              value: 'remove',
                              child: Text('Remove traveler'),
                            ),
                          ],
                        )
                      : null,
                ),
              if (owner && repository.mode != 'Offline demo')
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: editable
                          ? () => invite(context, 'editor')
                          : null,
                      child: const Text('Invite editor'),
                    ),
                    OutlinedButton(
                      onPressed: editable
                          ? () => invite(context, 'viewer')
                          : null,
                      child: const Text('Invite viewer'),
                    ),
                  ],
                ),
            ],
          ),
        ),
        if (repository.mode != 'Offline demo') ...[
          const SizedBox(height: 12),
          Panel(
            child: Wrap(
              spacing: 12,
              children: [
                TextButton(
                  onPressed: editable
                      ? () => run(
                          () => repository.saveSnapshot(trip),
                          success: 'Shared itinerary snapshot saved.',
                        )
                      : null,
                  child: const Text('Save snapshot'),
                ),
                TextButton(
                  onPressed: () => run(() async {
                    final count = await repository.snapshotSize(trip);
                    if (context.mounted) {
                      tell(
                        context,
                        'Stored snapshot has $count itinerary items.',
                      );
                    }
                  }),
                  child: const Text('Check snapshot'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _TripPhotoPanel(
            repository: repository,
            trip: trip,
            editable: editable,
          ),
        ],
      ],
    );
  }
}

class _TripPhotoPanel extends StatefulWidget {
  const _TripPhotoPanel({
    required this.repository,
    required this.trip,
    required this.editable,
  });

  final CircuitRepository repository;
  final Trip trip;
  final bool editable;

  @override
  State<_TripPhotoPanel> createState() => _TripPhotoPanelState();
}

class _TripPhotoPanelState extends State<_TripPhotoPanel> {
  Uint8List? photo;
  String? status;
  bool busy = false;
  double? progress;

  Future<void> upload() async {
    setState(() {
      busy = true;
      status = null;
    });
    try {
      final selected = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
      );
      if (selected == null || !mounted) return;
      final length = await selected.length();
      if (length == 0 || length > CircuitRepository.tripPhotoLimit) {
        throw const PlanException('Choose a photo between 1 byte and 5 MiB.');
      }
      final bytes = await selected.readAsBytes();
      final type = lookupMimeType('', headerBytes: bytes);
      if (type != 'image/jpeg' && type != 'image/png' && type != 'image/webp') {
        throw const PlanException('Choose a JPEG, PNG, or WebP photo.');
      }
      if (!mounted) return;
      setState(() => progress = 0);
      final upload = widget.repository.uploadTripPhoto(
        widget.trip,
        bytes,
        type!,
      );
      final subscription = upload.snapshotEvents.listen((snapshot) {
        if (mounted && snapshot.totalBytes > 0) {
          setState(
            () => progress = snapshot.bytesTransferred / snapshot.totalBytes,
          );
        }
      }, onError: (Object _) {});
      try {
        await upload;
      } finally {
        await subscription.cancel();
      }
      if (mounted) {
        setState(() {
          photo = bytes;
          status = 'Photo uploaded.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          status = error is PlanException ? error.toString() : 'Could not upload the photo. Check your connection and trip access.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          progress = null;
        });
      }
    }
  }

  Future<void> download() async {
    setState(() {
      busy = true;
      status = 'Downloading photo…';
    });
    try {
      final bytes = await widget.repository.downloadTripPhoto(widget.trip);
      if (mounted) {
        setState(() {
          photo = bytes;
          status = bytes == null ? 'No shared photo yet.' : 'Photo downloaded.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => status = 'Could not download the photo. Try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = photo;
    final fraction = progress;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Trip photo', style: Theme.of(context).textTheme.titleLarge),
          if (bytes != null)
            Image.memory(
              bytes,
              height: 160,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) =>
                  const Text('Unable to display this photo.'),
            ),
          if (fraction != null) ...[
            LinearProgressIndicator(
              value: fraction,
              semanticsLabel: 'Trip photo upload progress',
            ),
            Text('Uploading ${(fraction * 100).round()}%'),
          ],
          if (status != null) Text(status!),
          Wrap(
            spacing: 12,
            children: [
              if (widget.editable)
                TextButton(
                  onPressed: busy ? null : upload,
                  child: const Text('Upload photo'),
                ),
              TextButton(
                onPressed: busy ? null : download,
                child: const Text('Download photo'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayBar extends StatelessWidget {
  const _DayBar({required this.trip, required this.day, required this.onDay});
  final Trip trip;
  final String day;
  final ValueChanged<String> onDay;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final date in trip.days)
          Padding(
            padding: const EdgeInsets.only(right: 7),
            child: ChoiceChip(
              label: Text(date.substring(5)),
              selected: day == date,
              onSelected: (_) => onDay(date),
            ),
          ),
      ],
    ),
  );
}

class _Itinerary extends StatelessWidget {
  const _Itinerary({
    required this.trip,
    required this.day,
    required this.editable,
    required this.onDay,
    required this.update,
    required this.open,
  });
  final Trip trip;
  final String day;
  final bool editable;
  final ValueChanged<String> onDay;
  final Future<void> Function(Edit) update;
  final Future<void> Function(Record?) open;

  void reorder(List<Record> items, int start, int target) {
    if (!editable || target < 0 || target >= items.length || start == target) {
      return;
    }
    final original = items.map((item) => item['id'] as String).toList();
    final next = [...original];
    next.insert(target, next.removeAt(start));
    unawaited(update(Edit('order', before: original, after: next)));
  }

  @override
  Widget build(BuildContext context) {
    final entries = trip.itinerary
        .where((entry) => entry['day'] == day)
        .toList();
    final fixed = entries.where((entry) => entry['locked'] == true).toList();
    final flexible = entries.where((entry) => entry['locked'] != true).toList();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Itinerary', style: Theme.of(context).textTheme.headlineMedium),
        Text(trip.zone, style: const TextStyle(color: muted)),
        const SizedBox(height: 8),
        _DayBar(trip: trip, day: day, onDay: onDay),
        const SizedBox(height: 12),
        if (fixed.isNotEmpty) ...[
          Text(
            'Fixed race sessions',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (final entry in fixed) ...[
            Panel(
              child: _Entry(
                entry: entry,
                trip: trip,
                trailing: const Icon(Icons.lock_outline, color: teamRed),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
        Row(
          children: [
            Expanded(
              child: Text(
                'Your activities',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            if (editable)
              TextButton.icon(
                onPressed: () => open(null),
                icon: const Icon(Icons.add),
                label: const Text('Add activity'),
              ),
          ],
        ),
        if (flexible.isEmpty)
          const Panel(
            child: Text(
              'Add an activity or discover options that fit your day.',
            ),
          ),
        if (flexible.isNotEmpty)
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: flexible.length,
            onReorderItem: (oldIndex, newIndex) =>
                reorder(flexible, oldIndex, newIndex),
            itemBuilder: (context, index) {
              final entry = flexible[index];
              return Padding(
                key: ValueKey(entry['id']),
                padding: const EdgeInsets.only(bottom: 8),
                child: Panel(
                  child: _Entry(
                    entry: entry,
                    trip: trip,
                    trailing: editable
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PopupMenuButton<String>(
                                tooltip: 'Activity options',
                                onSelected: (action) async {
                                  switch (action) {
                                    case 'edit':
                                      await open(entry);
                                    case 'up':
                                      reorder(flexible, index, index - 1);
                                    case 'down':
                                      reorder(flexible, index, index + 1);
                                    case 'delete':
                                      if (await confirm(
                                        context,
                                        'Remove this activity?',
                                      )) {
                                        await update(
                                          Edit('itinerary', before: entry),
                                        );
                                      }
                                  }
                                },
                                itemBuilder: (_) => [
                                  const PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Edit schedule'),
                                  ),
                                  if (index > 0)
                                    const PopupMenuItem(
                                      value: 'up',
                                      child: Text('Move up'),
                                    ),
                                  if (index < flexible.length - 1)
                                    const PopupMenuItem(
                                      value: 'down',
                                      child: Text('Move down'),
                                    ),
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Remove'),
                                  ),
                                ],
                              ),
                              ReorderableDragStartListener(
                                index: index,
                                child: const Padding(
                                  padding: EdgeInsets.all(8),
                                  child: Tooltip(
                                    message: 'Drag to reorder',
                                    child: Icon(Icons.drag_handle_rounded),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : null,
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.entry, required this.trip, this.trailing});
  final Record entry;
  final Trip trip;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${clockLabel(entry['start'] as int)}–${clockLabel(entry['end'] as int)}',
              style: const TextStyle(
                color: teamRed,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              entry['name'] as String,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              '${entry['category']} · ${money(entry['cost'] as int, trip.currency)}',
              style: const TextStyle(color: muted),
            ),
          ],
        ),
      ),
      ?trailing,
    ],
  );
}

class _EventEditor extends StatefulWidget {
  const _EventEditor({
    required this.trip,
    required this.day,
    this.current,
    this.activity,
  });
  final Trip trip;
  final String day;
  final Record? current;
  final Activity? activity;
  @override
  State<_EventEditor> createState() => _EventEditorState();
}

class _EventEditorState extends State<_EventEditor> {
  late String day = widget.current?['day'] as String? ?? widget.day;
  late String category =
      widget.current?['category'] as String? ??
      widget.activity?.category ??
      categories.first;
  late final name = TextEditingController(
    text: widget.current?['name'] as String? ?? widget.activity?.name,
  );
  late final cost = TextEditingController(
    text:
        ((widget.current?['cost'] as int? ?? widget.activity?.cost ?? 0) / 100)
            .toStringAsFixed(2),
  );
  late final buffer = TextEditingController(
    text:
        (widget.current?['transfer'] as int? ?? widget.activity?.transfer ?? 0)
            .toString(),
  );
  late int start = widget.current?['start'] as int? ?? 600;
  late int end =
      widget.current?['end'] as int? ??
      (600 + (widget.activity?.duration ?? 60));

  Future<void> pick(bool first) async {
    final initial = first ? start : min(end, 1439);
    final choice = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial ~/ 60, minute: initial % 60),
    );
    if (choice == null || !mounted) return;
    setState(() {
      final value = choice.hour * 60 + choice.minute;
      if (first) {
        start = value;
      } else {
        end = value;
      }
    });
  }

  Future<void> save() async {
    try {
      final item = event(
        id: widget.current?['id'] as String? ?? newId(),
        name: name.text.trim(),
        day: day,
        start: start,
        end: end,
        category: category,
        cost: parseAmount(cost.text),
        transfer: int.tryParse(buffer.text) ?? -1,
      );
      verifyEvent(widget.trip, item, widget.trip.itinerary);
      final prior = widget.current;
      if (prior != null &&
          (prior['day'] != day ||
              prior['start'] != start ||
              prior['end'] != end)) {
        final accepted = await confirm(
          context,
          'Move to $day · ${clockLabel(start)}–${clockLabel(end)}?',
        );
        if (!accepted || !mounted) return;
      }
      if (mounted) Navigator.of(context).pop(item);
    } catch (error) {
      if (mounted) tell(context, error.toString());
    }
  }

  @override
  void dispose() {
    name.dispose();
    cost.dispose();
    buffer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.current == null ? 'Add activity' : 'Edit activity'),
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        TextField(
          controller: name,
          decoration: const InputDecoration(labelText: 'Activity name'),
        ),
        const SizedBox(height: 9),
        DropdownButtonFormField(
          initialValue: category,
          decoration: const InputDecoration(labelText: 'Category'),
          items: categories
              .map(
                (value) => DropdownMenuItem(value: value, child: Text(value)),
              )
              .toList(),
          onChanged: (value) => setState(() => category = value!),
        ),
        const SizedBox(height: 9),
        DropdownButtonFormField(
          initialValue: day,
          decoration: const InputDecoration(labelText: 'Trip day'),
          items: widget.trip.days
              .map(
                (value) => DropdownMenuItem(value: value, child: Text(value)),
              )
              .toList(),
          onChanged: (value) => setState(() => day = value!),
        ),
        const SizedBox(height: 9),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton(
              onPressed: () => pick(true),
              child: Text('Start ${clockLabel(start)}'),
            ),
            OutlinedButton(
              onPressed: () => pick(false),
              child: Text('End ${clockLabel(end)}'),
            ),
          ],
        ),
        const SizedBox(height: 9),
        TextField(
          controller: cost,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Estimated cost (${widget.trip.currency})',
          ),
        ),
        const SizedBox(height: 9),
        TextField(
          controller: buffer,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Travel minutes each way',
          ),
        ),
        const SizedBox(height: 15),
        FilledButton(onPressed: save, child: const Text('Save activity')),
      ],
    ),
  );
}

class _Discovery extends StatefulWidget {
  const _Discovery({
    required this.repository,
    required this.trip,
    required this.editable,
    required this.onAdd,
  });
  final CircuitRepository repository;
  final Trip trip;
  final bool editable;
  final ValueChanged<Activity> onAdd;
  @override
  State<_Discovery> createState() => _DiscoveryState();
}

class _DiscoveryState extends State<_Discovery> {
  final query = TextEditingController();
  String category = 'All';
  bool affordable = false;
  late Future<List<Activity>> result = search();
  Future<List<Activity>> search() =>
      widget.repository.discover(widget.trip, query.text, category);

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Text(
        'Discover ${widget.trip.city}',
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 12),
      TextField(
        controller: query,
        onSubmitted: (_) => setState(() => result = search()),
        decoration: InputDecoration(
          labelText: 'Search activities',
          suffixIcon: IconButton(
            tooltip: 'Search',
            icon: const Icon(Icons.search),
            onPressed: () => setState(() => result = search()),
          ),
        ),
      ),
      const SizedBox(height: 10),
      DropdownButtonFormField(
        initialValue: category,
        decoration: const InputDecoration(labelText: 'Category'),
        items: ['All', ...categories]
            .map((value) => DropdownMenuItem(value: value, child: Text(value)))
            .toList(),
        onChanged: (value) => setState(() {
          category = value!;
          result = search();
        }),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Within remaining budget'),
        value: affordable,
        onChanged: (value) => setState(() => affordable = value),
      ),
      FutureBuilder(
        future: result,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LinearProgressIndicator();
          }
          if (snapshot.hasError) {
            return TextButton(
              onPressed: () => setState(() => result = search()),
              child: const Text('Search failed. Retry'),
            );
          }
          final activities = (snapshot.data ?? [])
              .where(
                (item) =>
                    !affordable ||
                    item.cost <= widget.trip.budget - widget.trip.spent,
              )
              .toList();
          if (activities.isEmpty) {
            return const Panel(
              child: Text(
                'No results for these filters. Try a broader search.',
              ),
            );
          }
          return Column(
            children: [
              for (final item in activities) ...[
                _ActivityCard(
                  activity: item,
                  trip: widget.trip,
                  onTap: widget.editable ? () => widget.onAdd(item) : null,
                  action: 'Add to plan',
                ),
                const SizedBox(height: 9),
              ],
            ],
          );
        },
      ),
    ],
  );
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    required this.activity,
    required this.trip,
    required this.action,
    this.onTap,
    this.explanation,
  });
  final Activity activity;
  final Trip trip;
  final String action;
  final VoidCallback? onTap;
  final String? explanation;
  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          activity.category.toUpperCase(),
          style: const TextStyle(
            color: teamRed,
            fontWeight: FontWeight.w800,
            fontSize: 11,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(activity.name, style: Theme.of(context).textTheme.titleLarge),
        Text(activity.description, style: const TextStyle(color: muted)),
        const SizedBox(height: 8),
        Text(
          '${money(activity.cost, trip.currency)} est. · ${activity.duration} min',
        ),
        Text(
          activity.verified
              ? activity.source
              : '${activity.source} · Hours or transit unverified',
          style: const TextStyle(color: muted),
        ),
        if (explanation != null)
          Padding(
            padding: const EdgeInsets.only(top: 9),
            child: Text(explanation!),
          ),
        if (onTap != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: onTap, child: Text(action)),
          ),
      ],
    ),
  );
}

class _Suggestions extends StatefulWidget {
  const _Suggestions({
    required this.trip,
    required this.day,
    required this.onDay,
    required this.repository,
    required this.editable,
    required this.onAdd,
  });
  final Trip trip;
  final String day;
  final ValueChanged<String> onDay;
  final CircuitRepository repository;
  final bool editable;
  final ValueChanged<Suggestion> onAdd;
  @override
  State<_Suggestions> createState() => _SuggestionsState();
}

class _SuggestionsState extends State<_Suggestions> {
  int start = 540, end = 1080;
  final group = <String>{};

  Future<void> pick(bool first) async {
    final minute = first ? start : end;
    final value = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
    );
    if (!mounted || value == null) return;
    setState(() {
      if (first) {
        start = value.hour * 60 + value.minute;
      } else {
        end = value.hour * 60 + value.minute;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final remaining = trip.budget - trip.spent;
    final ranking = rankActivities(
      RecommendationInput(
        windowStart: start,
        windowEnd: end,
        remaining: remaining,
        activities: sampleActivities(trip.city),
        existing: scheduledEvents(trip, widget.day),
        preferences: [widget.repository.tastes, if (group.isNotEmpty) group],
        minimumTransfer: widget.repository.minTransfer,
      ),
    );
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Suggested stops',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        Text(
          '${money(remaining, trip.currency)} remaining · Sample catalog',
          style: const TextStyle(color: muted),
        ),
        const SizedBox(height: 8),
        _DayBar(trip: trip, day: widget.day, onDay: widget.onDay),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton(
              onPressed: () => pick(true),
              child: Text('After ${clockLabel(start)}'),
            ),
            OutlinedButton(
              onPressed: () => pick(false),
              child: Text('Before ${clockLabel(end)}'),
            ),
          ],
        ),
        const Text('Optional group preferences'),
        Wrap(
          spacing: 7,
          children: [
            for (final category in categories)
              FilterChip(
                label: Text(category),
                selected: group.contains(category),
                onSelected: (value) => setState(() {
                  if (value) {
                    group.add(category);
                  } else {
                    group.remove(category);
                  }
                }),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (ranking.choices.isEmpty)
          Panel(
            child: Text(
              end <= start ? 'Choose an end time later than your start time.' : 'No verified sample activity fits this window and budget. Try another day or check discovery manually.',
            ),
          ),
        for (final choice in ranking.choices) ...[
          _ActivityCard(
            activity: choice.activity,
            trip: trip,
            action: 'Preview',
            explanation:
                '${clockLabel(choice.start)}–${clockLabel(choice.end)} · '
                '${choice.activity.transfer} min travel each way · '
                '${(choice.preference * 100).round()}% preference match',
            onTap: widget.editable
                ? () async {
                    unawaited(widget.repository.track('suggestion_preview'));
                    final accepted = await confirm(
                      context,
                      'Add ${choice.activity.name} on ${widget.day} at ${clockLabel(choice.start)}?',
                    );
                    if (mounted && accepted) widget.onAdd(choice);
                  }
                : null,
          ),
          const SizedBox(height: 9),
        ],
        if (ranking.excluded.isNotEmpty)
          ExpansionTile(
            title: const Text('Why were options excluded?'),
            children: [
              for (final reason in ranking.excluded.entries)
                ListTile(
                  dense: true,
                  title: Text(reason.key),
                  subtitle: Text(reason.value),
                ),
            ],
          ),
      ],
    );
  }
}
