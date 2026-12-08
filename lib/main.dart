import 'package:flutter/material.dart';

import 'app.dart';
import 'repository.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    runApp(CircuitSide(repository: await CircuitRepository.open()));
  } catch (_) {
    runApp(
      MaterialApp(
        theme: circuitTheme(),
        home: const Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'CircuitSide could not start. Check the Firebase configuration and reopen the app.',
              ),
            ),
          ),
        ),
      ),
    );
  }
}
