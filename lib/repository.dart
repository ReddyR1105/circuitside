import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'plan.dart';
import 'recommendations.dart';

class CircuitRepository extends ChangeNotifier {
  CircuitRepository(
    this.preferences, {
    this.cloud = false,
    this.emulator = false,
    this.dashboardDemo = false,
    this.backendApp,
  }) {
    if (cloud) {
      _authListener = _auth.authStateChanges().listen(_onUser);
    } else if (preferences.getBool('demo-session') == true) {
      _restoreDemo();
    }
  }

  static Future<CircuitRepository> open() async {
    final preferences = await SharedPreferences.getInstance();
    const project = String.fromEnvironment('FIREBASE_PROJECT_ID');
    const host = String.fromEnvironment('FIREBASE_EMULATOR_HOST');
    const dashboard = bool.fromEnvironment('FIREBASE_DASHBOARD_DEMO');
    if (project.isEmpty) return CircuitRepository(preferences);
    if (dashboard) {
      if (project != 'demo-circuitside' || host.isEmpty) {
        throw StateError('The dashboard demo requires the local trip backend.');
      }
      final defaultApp = await Firebase.initializeApp();
      if (defaultApp.options.projectId.startsWith('demo-')) {
        throw StateError(
          'The dashboard demo requires native Firebase configuration.',
        );
      }
    }
    final backendApp = await Firebase.initializeApp(
      name: dashboard ? 'circuit-local' : null,
      options: const FirebaseOptions(
        apiKey: String.fromEnvironment(
          'FIREBASE_API_KEY',
          defaultValue: 'demo-api-key',
        ),
        appId: String.fromEnvironment(
          'FIREBASE_APP_ID',
          defaultValue: '1:1234567890:android:1111111111111111',
        ),
        messagingSenderId: String.fromEnvironment(
          'FIREBASE_SENDER_ID',
          defaultValue: '1234567890',
        ),
        projectId: project,
        storageBucket: String.fromEnvironment('FIREBASE_STORAGE_BUCKET'),
      ),
    );
    if (host.isNotEmpty) {
      const offset = int.fromEnvironment('FIREBASE_EMULATOR_PORT_OFFSET');
      await FirebaseAuth.instanceFor(app: backendApp)
          .useAuthEmulator(host, 9099 + offset);
      FirebaseFirestore.instanceFor(app: backendApp)
          .useFirestoreEmulator(host, 8080 + offset);
      FirebaseFunctions.instanceFor(app: backendApp)
          .useFunctionsEmulator(host, 5001 + offset);
      await FirebaseStorage.instanceFor(app: backendApp)
          .useStorageEmulator(host, 9199 + offset);
    }
    if (host.isEmpty || dashboard) {
      FlutterError.onError =
          FirebaseCrashlytics.instance.recordFlutterFatalError;
    }
    final repository = CircuitRepository(
      preferences,
      cloud: true,
      emulator: host.isNotEmpty,
      dashboardDemo: dashboard,
      backendApp: backendApp,
    );
    if (repository._cloudDashboards) {
      unawaited(
        repository.refreshRemoteConfig().catchError(repository._record),
      );
    }
    return repository;
  }

  final SharedPreferences preferences;
  final bool cloud, emulator, dashboardDemo;
  final FirebaseApp? backendApp;
  FirebaseAuth get _auth => FirebaseAuth.instanceFor(app: backendApp!);
  FirebaseFirestore get _firestore =>
      FirebaseFirestore.instanceFor(app: backendApp!);
  FirebaseFunctions get _functions =>
      FirebaseFunctions.instanceFor(app: backendApp!);
  FirebaseStorage get _storage => FirebaseStorage.instanceFor(app: backendApp!);
  bool get _cloudDashboards => cloud && (!emulator || dashboardDemo);
  String get mode => _local
      ? 'Offline demo'
      : dashboardDemo
      ? 'Local trips • live Firebase dashboards'
      : emulator
      ? 'Firebase emulator'
      : 'Firebase';
  bool demo = false;
  bool get _local => !cloud || demo;
  String? uid;
  String displayName = 'Traveler';
  List<Trip> trips = [];
  List<Record> templates = [];
  Set<String> tastes = {'Motorsport'};
  bool cached = false;
  bool loadingTrips = false;
  String? syncError;
  int minTransfer = 0;
  StreamSubscription<User?>? _authListener;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _tripListener;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _profileListener;

  static const _demoUser = 'demo-traveler';

  Future<void> refreshRemoteConfig() async {
    final config = FirebaseRemoteConfig.instance;
    await config.setDefaults({'minimum_transfer_minutes': 0});
    await config.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 8),
        minimumFetchInterval: dashboardDemo
            ? Duration.zero
            : const Duration(hours: 1),
      ),
    );
    await config.fetchAndActivate();
    minTransfer = config.getInt('minimum_transfer_minutes').clamp(0, 90);
    notifyListeners();
  }

  Future<void> _record(Object error) async {
    if (_cloudDashboards) {
      try {
        await FirebaseCrashlytics.instance.recordError(
          error,
          StackTrace.current,
        );
      } catch (_) {
        // The diagnostics service must remain optional during an outage.
      }
    }
  }

  Future<Record> _call(String name, Record data) async {
    try {
      final result = await _functions
          .httpsCallable(
            name,
            options: HttpsCallableOptions(timeout: const Duration(seconds: 12)),
          )
          .call(data);
      return record(result.data);
    } on FirebaseFunctionsException catch (error) {
      if ([
        'unavailable',
        'deadline-exceeded',
        'internal',
      ].contains(error.code)) {
        throw const PlanException(
          'The trip server could not confirm this action. Check the connection and retry.',
        );
      }
      throw PlanException(
        error.message ?? 'This trip action could not be completed.',
      );
    }
  }

  void _onUser(User? user) {
    _tripListener?.cancel();
    _profileListener?.cancel();
    if (demo) return;
    uid = user?.uid;
    displayName = user?.displayName ?? 'Traveler';
    trips = [];
    templates = [];
    tastes = {'Motorsport'};
    cached = false;
    syncError = null;
    loadingTrips = user != null;
    if (user != null) {
      final firestore = _firestore;
      _profileListener = firestore
          .collection('users')
          .doc(user.uid)
          .snapshots()
          .listen((snapshot) {
            final profile = snapshot.data();
            if (profile == null) return;
            displayName = profile['name'] as String? ?? displayName;
            templates = records(profile['templates']);
            tastes = (profile['tastes'] as List? ?? ['Motorsport'])
                .cast<String>()
                .toSet();
            notifyListeners();
          });
      _tripListener = firestore
          .collection('trips')
          .where('memberIds', arrayContains: user.uid)
          .orderBy('start')
          .snapshots(includeMetadataChanges: true)
          .listen(
            (snapshot) {
              loadingTrips = false;
              cached = snapshot.metadata.isFromCache;
              syncError = null;
              trips = [
                for (final doc in snapshot.docs) Trip(doc.id, doc.data()),
              ];
              notifyListeners();
            },
            onError: (Object error) {
              loadingTrips = false;
              syncError = 'Trip sync is unavailable. Check your connection or permissions.';
              notifyListeners();
            },
          );
    }
    notifyListeners();
  }

  String _checkedName(String value) => checkedText(value, 'Display name', 40);

  Future<void> signIn(String email, String password, {String? name}) async {
    if (!cloud) {
      throw const PlanException('This build is configured for offline demo.');
    }
    final address = email.trim();
    if (!RegExp(r'^[^@ ]+@[^@ ]+\.[^@ ]+$').hasMatch(address) ||
        password.length < 6) {
      throw const PlanException(
        'Enter a valid email and a password of at least six characters.',
      );
    }
    try {
      if (name == null) {
        await _auth.signInWithEmailAndPassword(
          email: address,
          password: password,
        );
      } else {
        final display = _checkedName(name);
        final credential = await _auth.createUserWithEmailAndPassword(
          email: address,
          password: password,
        );
        await credential.user!.updateDisplayName(display);
        await _firestore.collection('users').doc(credential.user!.uid).set({
          'name': display,
          'tastes': ['Motorsport'],
          'templates': <Record>[],
        });
      }
    } on FirebaseAuthException catch (error) {
      throw PlanException(switch (error.code) {
        'email-already-in-use' => 'This email already has an account.',
        'network-request-failed' =>
          'Unable to connect. Check the network and retry.',
        _ => 'Could not sign in. Check your account details and try again.',
      });
    }
  }

  Future<void> resetPassword(String email) async {
    if (!cloud) {
      throw const PlanException('Password reset needs a Firebase build.');
    }
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  bool get supportsGitHub =>
      cloud &&
      (kIsWeb ||
          defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> signInWithGitHub() async {
    final auth = _auth;
    final provider = GithubAuthProvider();
    final credential = kIsWeb
        ? await auth.signInWithPopup(provider)
        : await auth.signInWithProvider(provider);
    final user = credential.user;
    if (user == null) return;
    final firestore = _firestore;
    final profile = firestore.collection('users').doc(user.uid);
    await firestore.runTransaction((transaction) async {
      if ((await transaction.get(profile)).exists) return;
      final suppliedName = (user.displayName ?? '').trim();
      transaction.set(profile, {
        'name': suppliedName.isEmpty
            ? 'Traveler'
            : String.fromCharCodes(suppliedName.runes.take(40)),
        'tastes': ['Motorsport'],
        'templates': <Record>[],
      });
    });
  }

  Future<void> startDemo() async {
    demo = true;
    if (cloud) await _auth.signOut();
    await preferences.setBool('demo-session', true);
    _restoreDemo();
    if (trips.isEmpty && !preferences.containsKey('demo-trips')) {
      final today = DateTime.now();
      final draft = TripDraft(
        name: 'Montréal race weekend',
        city: 'Montréal',
        zone: 'America/Toronto',
        currency: 'CAD',
        start: dateKey(today),
        end: dateKey(DateTime(today.year, today.month, today.day + 1)),
        budget: 30000,
        seedRace: true,
      );
      trips = [
        createPlan('sample-montreal', draft.toJson(), _demoUser, displayName),
      ];
      await _saveDemo();
    }
    notifyListeners();
  }

  void _restoreDemo() {
    demo = true;
    uid = _demoUser;
    displayName = preferences.getString('demo-name') ?? 'Guest planner';
    tastes = (preferences.getStringList('demo-tastes') ?? ['Motorsport'])
        .toSet();
    trips = records(jsonDecode(preferences.getString('demo-trips') ?? '[]'))
        .map((entry) => Trip(entry['id'] as String, record(entry['plan'])))
        .toList();
    templates = records(
      jsonDecode(preferences.getString('demo-templates') ?? '[]'),
    );
    loadingTrips = false;
    syncError = null;
    cached = false;
  }

  Future<void> _saveDemo() async {
    await preferences.setString(
      'demo-trips',
      jsonEncode([
        for (final trip in trips) {'id': trip.id, 'plan': trip.data},
      ]),
    );
  }

  Future<void> signOut() async {
    if (_local) {
      await preferences.setBool('demo-session', false);
      demo = false;
      uid = null;
      trips = [];
      templates = [];
      notifyListeners();
    } else {
      await _auth.signOut();
    }
  }

  Future<void> saveProfile(String name, Set<String> choices) async {
    final validName = _checkedName(name);
    if (_local) {
      await preferences.setString('demo-name', validName);
      await preferences.setStringList('demo-tastes', choices.toList());
    } else {
      await _auth.currentUser?.updateDisplayName(validName);
      await _firestore.collection('users').doc(uid).set({
        'name': validName,
        'tastes': choices.toList(),
      }, SetOptions(merge: true));
    }
    displayName = validName;
    tastes = {...choices};
    notifyListeners();
  }

  Future<void> saveTemplate(Record template) async {
    final next = [...templates, template];
    if (next.length > 15) {
      throw const PlanException('You can keep up to 15 templates.');
    }
    if (_local) {
      await preferences.setString('demo-templates', jsonEncode(next));
    } else {
      await _firestore.collection('users').doc(uid).update({
        'templates': FieldValue.arrayUnion([template]),
      });
    }
    templates = next;
    notifyListeners();
  }

  Future<String> createTrip(TripDraft draft) async {
    if (uid == null) throw const PlanException('Sign in to create a trip.');
    final id = newId();
    final local = createPlan(id, draft.toJson(), uid!, displayName);
    if (_local) {
      trips = [...trips, local];
      await _saveDemo();
    } else {
      final response = await _call('createTrip', {
        'id': id,
        'draft': draft.toJson(),
      });
      _updateTrip(Trip(id, record(response['trip'])));
      await track('trip_created');
    }
    notifyListeners();
    return id;
  }

  void _updateTrip(Trip next) {
    final index = trips.indexWhere((trip) => trip.id == next.id);
    if (index == -1) {
      trips = [...trips, next];
    } else if (trips[index].version <= next.version) {
      trips = [...trips]..[index] = next;
    }
  }

  Future<void> editTrip(Trip trip, Edit edit) async {
    if (uid == null) throw const PlanException('Sign in to edit a trip.');
    final latest = trips.firstWhere(
      (item) => item.id == trip.id,
      orElse: () => trip,
    );
    final next = applyEdit(latest, edit, uid!);
    if (_local) {
      _updateTrip(next);
      await _saveDemo();
    } else {
      final result = await _call('editTrip', {
        'id': trip.id,
        'edit': edit.toJson(),
      });
      _updateTrip(Trip(trip.id, record(result['trip'])));
    }
    notifyListeners();
  }

  Future<String> makeInvite(Trip trip, String role) async {
    if (_local) {
      throw const PlanException(
        'Invitation codes require a connected Firebase build.',
      );
    }
    final result = await _call('makeInvite', {'id': trip.id, 'role': role});
    return result['code'] as String;
  }

  Future<String> joinTrip(String code) async {
    if (_local) throw const PlanException('Joining a trip requires Firebase.');
    final result = await _call('joinTrip', {'code': code.trim().toUpperCase()});
    final id = result['id'] as String;
    _updateTrip(Trip(id, record(result['trip'])));
    notifyListeners();
    return id;
  }

  Future<void> changeMember(Trip trip, String member, String? role) async {
    if (_local) {
      throw const PlanException(
        'Members are managed in a connected Firebase build.',
      );
    }
    final result = await _call('changeMember', {
      'id': trip.id,
      'member': member,
      'role': role,
    });
    _updateTrip(Trip(trip.id, record(result['trip'])));
    notifyListeners();
  }

  Future<List<Activity>> discover(
    Trip trip,
    String query,
    String category,
  ) async {
    if (!_local && query.trim().isNotEmpty) {
      try {
        final result = await _call('discover', {
          'id': trip.id,
          'query': query.trim(),
          'category': category,
        });
        if (result['available'] == true) {
          return records(result['activities']).map(Activity.fromJson).toList();
        }
      } on PlanException {
        // Fall back to the labeled, deterministic sample catalog.
      }
    }
    final text = query.toLowerCase().trim();
    return sampleActivities(trip.city)
        .where(
          (activity) =>
              (category == 'All' || activity.category == category) &&
              (text.isEmpty ||
                  '${activity.name} ${activity.description}'
                      .toLowerCase()
                      .contains(text)),
        )
        .toList();
  }

  Future<void> saveSnapshot(Trip trip) async {
    if (_local) {
      throw const PlanException('Shared snapshots require Firebase Storage.');
    }
    final bytes = Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'name': trip.name,
          'zone': trip.zone,
          'itinerary': trip.itinerary,
        }),
      ),
    );
    await _storage
        .ref('trips/${trip.id}/itinerary.json')
        .putData(bytes, SettableMetadata(contentType: 'application/json'));
  }

  Future<int> snapshotSize(Trip trip) async {
    if (_local) {
      throw const PlanException('Shared snapshots require Firebase Storage.');
    }
    final data = await _storage
        .ref('trips/${trip.id}/itinerary.json')
        .getData();
    return records(record(jsonDecode(utf8.decode(data!)))['itinerary']).length;
  }

  static const tripPhotoLimit = 5 * 1024 * 1024;

  UploadTask uploadTripPhoto(Trip trip, Uint8List bytes, String contentType) {
    return _storage
        .ref('trips/${trip.id}/photo')
        .putData(bytes, SettableMetadata(contentType: contentType));
  }

  Future<Uint8List?> downloadTripPhoto(Trip trip) async {
    try {
      return await _storage
          .ref('trips/${trip.id}/photo')
          .getData(tripPhotoLimit);
    } on FirebaseException catch (error) {
      if (error.code == 'object-not-found') return null;
      rethrow;
    }
  }

  Future<void> enableNotifications() async {
    if (_local || !_cloudDashboards) {
      throw const PlanException(
        'Push notifications need the cloud Android build.',
      );
    }
    final messaging = FirebaseMessaging.instance;
    final permission = await messaging.requestPermission();
    if (permission.authorizationStatus == AuthorizationStatus.denied) {
      throw const PlanException('Notification permission was declined.');
    }
    final registration =
        await Future.wait<Object?>([
          messaging.onRegistered.first,
          messaging.register().then<Object?>((_) => null),
        ]).timeout(
          const Duration(seconds: 15),
          onTimeout: () {
            throw const PlanException('Notification registration timed out.');
          },
        );
    final token = registration.first as String;
    if (dashboardDemo) {
      await messaging.subscribeToTopic('circuitside-demo');
      return;
    }
    await _firestore.collection('users').doc(uid).set({
      'notificationToken': token,
    }, SetOptions(merge: true));
  }

  Future<void> track(String event) async {
    if (!_local && _cloudDashboards) {
      try {
        await FirebaseAnalytics.instance.logEvent(name: event);
      } catch (error) {
        await _record(error);
      }
    }
  }

  void crashForDashboardTest() {
    if (dashboardDemo && kDebugMode) {
      FirebaseCrashlytics.instance.crash();
    }
  }

  @override
  void dispose() {
    _authListener?.cancel();
    _tripListener?.cancel();
    _profileListener?.cancel();
    super.dispose();
  }
}
