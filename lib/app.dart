import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'forms.dart';
import 'plan.dart';
import 'repository.dart';
import 'theme.dart';
import 'trip_screen.dart';

class CircuitSide extends StatefulWidget {
  const CircuitSide({super.key, required this.repository});
  final CircuitRepository repository;

  @override
  State<CircuitSide> createState() => _CircuitSideState();
}

class _CircuitSideState extends State<CircuitSide> {
  final navigation = GlobalKey<NavigatorState>();
  final messages = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<RemoteMessage>? foreground;
  StreamSubscription<RemoteMessage>? opened;

  @override
  void initState() {
    super.initState();
    if (!widget.repository.dashboardDemo) return;
    foreground = FirebaseMessaging.onMessage.listen((message) {
      final title = message.notification?.title ?? message.data['title'];
      messages.currentState?.showSnackBar(
        SnackBar(
          content: Text(title is String ? title : 'CircuitSide notification'),
          action: message.data['link'] == 'circuitside://trips'
              ? SnackBarAction(
                  label: 'Open trips',
                  onPressed: () => openMessage(message),
                )
              : null,
        ),
      );
    });
    opened = FirebaseMessaging.onMessageOpenedApp.listen(openMessage);
    unawaited(
      FirebaseMessaging.instance
          .getInitialMessage()
          .then((message) {
            if (message != null && mounted) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) openMessage(message);
              });
            }
          })
          .catchError((Object _) {}),
    );
  }

  void openMessage(RemoteMessage message) {
    if (message.data['link'] == 'circuitside://trips') {
      navigation.currentState?.popUntil((route) => route.isFirst);
    }
  }

  @override
  void dispose() {
    foreground?.cancel();
    opened?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'CircuitSide',
    debugShowCheckedModeBanner: false,
    theme: circuitTheme(),
    navigatorKey: navigation,
    scaffoldMessengerKey: messages,
    home: ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) => widget.repository.uid == null
          ? _Welcome(repository: widget.repository)
          : Dashboard(repository: widget.repository),
    ),
  );
}

class _Welcome extends StatefulWidget {
  const _Welcome({required this.repository});
  final CircuitRepository repository;
  @override
  State<_Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<_Welcome> {
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  bool registering = false, busy = false;

  Future<void> run(Future<void> Function() action) async {
    setState(() => busy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) tell(context, error.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 535),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 30),
              const Row(
                children: [
                  Icon(Icons.flag_rounded, color: teamRed),
                  SizedBox(width: 8),
                  Text(
                    'CircuitSide',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              const SizedBox(height: 23),
              const RaceHero(
                tag: 'RACE WEEKEND PLANNER',
                title: 'Plan your\nrace weekend',
                detail: 'Build an itinerary around race sessions and share it with your group.',
              ),
              const SizedBox(height: 22),
              if (widget.repository.cloud) ...[
                if (registering) ...[
                  TextField(
                    controller: name,
                    decoration: const InputDecoration(
                      labelText: 'Display name',
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password'),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: busy
                      ? null
                      : () => run(
                          () => widget.repository.signIn(
                            email.text,
                            password.text,
                            name: registering ? name.text : null,
                          ),
                        ),
                  child: Text(registering ? 'Create account' : 'Sign in'),
                ),
                Wrap(
                  spacing: 10,
                  children: [
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => setState(() => registering = !registering),
                      child: Text(
                        registering ? 'Back to sign in' : 'Create an account',
                      ),
                    ),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => run(() async {
                              await widget.repository.resetPassword(email.text);
                              if (context.mounted) {
                                tell(
                                  context,
                                  widget.repository.emulator
                                      ? 'Open the reset link in the local Authentication emulator log.'
                                      : 'Check your inbox for reset instructions.',
                                );
                              }
                            }),
                      child: const Text('Reset password'),
                    ),
                  ],
                ),
                if (widget.repository.supportsGitHub)
                  OutlinedButton(
                    onPressed: busy
                        ? null
                        : () => run(widget.repository.signInWithGitHub),
                    child: Text(
                      widget.repository.emulator
                          ? 'Continue with GitHub (emulator)'
                          : 'Continue with GitHub',
                    ),
                  ),
              ],
              FilledButton.icon(
                onPressed: busy ? null : () => run(widget.repository.startDemo),
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text('Open offline demo'),
              ),
              const SizedBox(height: 8),
              const Text(
                'Sample activities and race times are for demonstration.',
                style: TextStyle(color: muted),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class Dashboard extends StatelessWidget {
  const Dashboard({super.key, required this.repository});
  final CircuitRepository repository;

  void open(BuildContext context, String id) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TripScreen(repository: repository, id: id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text(
        'CircuitSide',
        style: TextStyle(fontWeight: FontWeight.w900),
      ),
      actions: [
        IconButton(
          tooltip: 'Profile and preferences',
          icon: const Icon(Icons.account_circle_outlined),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => _Profile(repository: repository),
            ),
          ),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
      children: [
        RaceHero(
          tag: repository.mode.toUpperCase(),
          title: 'My race\nweekends',
          detail: 'Plan the race, the city and everything in between.',
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('New trip'),
                onPressed: () async {
                  final id = await Navigator.of(context).push<String>(
                    MaterialPageRoute(
                      builder: (_) => _CreateTrip(repository: repository),
                    ),
                  );
                  if (context.mounted && id != null) open(context, id);
                },
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.key_rounded),
              label: const Text('Join'),
              onPressed: () async {
                final code = await askText(
                  context,
                  'Join a race weekend',
                  'Invitation code',
                );
                if (!context.mounted || code == null) return;
                try {
                  final id = await repository.joinTrip(code);
                  if (context.mounted) open(context, id);
                } catch (error) {
                  if (context.mounted) tell(context, error.toString());
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 22),
        Text('Your trips', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 10),
        if (repository.loadingTrips) const LinearProgressIndicator(),
        if (repository.cached)
          const Text(
            'Showing the last synced trips.',
            style: TextStyle(color: muted),
          ),
        if (repository.syncError case final error?)
          Text(error, style: const TextStyle(color: teamRed)),
        if (repository.trips.isEmpty && !repository.loadingTrips)
          const Panel(
            child: Text('Create a trip or join one using an invitation code.'),
          ),
        for (final trip in repository.trips) ...[
          Panel(
            padding: EdgeInsets.zero,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: const CircleAvatar(
                backgroundColor: Color(0xfff6dfe0),
                foregroundColor: teamRed,
                child: Icon(Icons.flag_outlined),
              ),
              title: Text(
                trip.name,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                '${trip.city}  ·  ${trip.start}\n${trip.itinerary.length} itinerary items',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => open(context, trip.id),
            ),
          ),
          const SizedBox(height: 9),
        ],
      ],
    ),
  );
}

class _CreateTrip extends StatefulWidget {
  const _CreateTrip({required this.repository});
  final CircuitRepository repository;
  @override
  State<_CreateTrip> createState() => _CreateTripState();
}

class _CreateTripState extends State<_CreateTrip> {
  final title = TextEditingController();
  final city = TextEditingController();
  final zone = TextEditingController(text: 'America/Toronto');
  final budget = TextEditingController(text: '300');
  DateTime start = DateTime.now();
  DateTime end = DateTime.now().add(const Duration(days: 2));
  String currency = 'CAD';
  bool sample = true, busy = false;

  Future<void> pick(bool first) async {
    final selected = await showDatePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
      initialDate: first ? start : end,
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (first) {
        start = selected;
        if (end.isBefore(start)) end = start;
      } else {
        end = selected;
      }
    });
  }

  Future<void> create() async {
    setState(() => busy = true);
    try {
      final cents = parseAmount(budget.text);
      final id = await widget.repository.createTrip(
        TripDraft(
          name: title.text,
          city: city.text,
          zone: zone.text,
          currency: currency,
          start: dateKey(start),
          end: dateKey(end),
          budget: cents,
          seedRace: sample,
        ),
      );
      if (mounted) Navigator.of(context).pop(id);
    } catch (error) {
      if (mounted) tell(context, error.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    title.dispose();
    city.dispose();
    zone.dispose();
    budget.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('New race weekend')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Trip details', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 15),
        TextField(
          controller: title,
          decoration: const InputDecoration(labelText: 'Trip name'),
        ),
        const SizedBox(height: 9),
        TextField(
          controller: city,
          decoration: const InputDecoration(labelText: 'Destination'),
        ),
        const SizedBox(height: 9),
        TextField(
          controller: zone,
          decoration: const InputDecoration(
            labelText: 'Time zone',
            helperText: 'Example: America/Toronto',
          ),
        ),
        const SizedBox(height: 9),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton(
              onPressed: () => pick(true),
              child: Text('Start ${dateKey(start)}'),
            ),
            OutlinedButton(
              onPressed: () => pick(false),
              child: Text('End ${dateKey(end)}'),
            ),
          ],
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: budget,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Trip budget'),
              ),
            ),
            const SizedBox(width: 10),
            DropdownButton<String>(
              value: currency,
              items: ['CAD', 'USD', 'EUR', 'GBP', 'AUD']
                  .map(
                    (option) =>
                        DropdownMenuItem(value: option, child: Text(option)),
                  )
                  .toList(),
              onChanged: (value) => setState(() => currency = value!),
            ),
          ],
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Add sample race sessions'),
          subtitle: const Text('Creates two labeled, locked sessions.'),
          value: sample,
          onChanged: (value) => setState(() => sample = value),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: busy ? null : create,
          child: const Text('Create trip'),
        ),
      ],
    ),
  );
}

class _Profile extends StatefulWidget {
  const _Profile({required this.repository});
  final CircuitRepository repository;
  @override
  State<_Profile> createState() => _ProfileState();
}

class _ProfileState extends State<_Profile> {
  late final name = TextEditingController(text: widget.repository.displayName);
  late final tastes = {...widget.repository.tastes};
  bool busy = false;

  Future<void> perform(Future<void> Function() action, String feedback) async {
    setState(() => busy = true);
    try {
      await action();
      if (mounted && feedback.isNotEmpty) tell(context, feedback);
    } catch (error) {
      if (mounted) tell(context, error.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Traveler profile')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        TextField(
          controller: name,
          decoration: const InputDecoration(labelText: 'Display name'),
        ),
        const SizedBox(height: 18),
        Text(
          'Activity preferences',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final category in categories)
              FilterChip(
                label: Text(category),
                selected: tastes.contains(category),
                onSelected: (selected) => setState(() {
                  if (selected) {
                    tastes.add(category);
                  } else {
                    tastes.remove(category);
                  }
                }),
              ),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: busy
              ? null
              : () => perform(
                  () => widget.repository.saveProfile(name.text, tastes),
                  'Profile saved.',
                ),
          child: const Text('Save profile'),
        ),
        OutlinedButton.icon(
          onPressed: busy
              ? null
              : () => perform(
                  widget.repository.enableNotifications,
                  widget.repository.dashboardDemo
                      ? 'Subscribed to circuitside-demo.'
                      : 'Trip notifications enabled.',
                ),
          icon: const Icon(Icons.notifications_outlined),
          label: const Text('Enable notifications'),
        ),
        if (widget.repository.dashboardDemo) ...[
          OutlinedButton(
            onPressed: busy
                ? null
                : () => perform(() async {
                    await widget.repository.refreshRemoteConfig();
                    if (context.mounted) {
                      tell(
                        context,
                        'Minimum transfer: ${widget.repository.minTransfer} minutes.',
                      );
                    }
                  }, ''),
            child: const Text('Fetch Firebase Remote Config'),
          ),
          if (kDebugMode)
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () async {
                      final accepted = await confirm(
                        context,
                        'Force a test crash and close the app?',
                      );
                      if (accepted && context.mounted) {
                        widget.repository.crashForDashboardTest();
                      }
                    },
              child: const Text('Force test crash'),
            ),
        ],
        TextButton(
          onPressed: busy
              ? null
              : () => perform(() async {
                  await widget.repository.signOut();
                  if (context.mounted) Navigator.of(context).pop();
                }, ''),
          child: const Text('Sign out'),
        ),
      ],
    ),
  );
}
