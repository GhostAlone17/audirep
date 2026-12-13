import 'dart:async';
import 'package:audi_rep/app.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      debugPrint('FLUTTER ERROR: ${details.exception}');
      debugPrint('STACK: ${details.stack}');
    };

    runApp(
      const ProviderScope(
        child: AudiRepApp(),
      ),
    );
  }, (error, stack) {
    debugPrint('UNCAUGHT ERROR: $error');
    debugPrint('STACK: $stack');
  });
}
