import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app.dart';
import 'core/database/database_service.dart';
import 'core/database/notification_service.dart';
import 'core/providers.dart';
import 'features/settings/providers/settings_repository.dart';

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    FlutterError.onError = (details) {
      debugPrint('Flutter error: ${details.exceptionAsString()}');
      debugPrint('Stack trace: ${details.stack}');
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      debugPrint('Uncaught error: $error');
      debugPrint('Stack trace: $stack');
      return true;
    };

    SettingsRepository? settings;
    try {
      await NotificationService.initialize();
      await NotificationService.requestPermission();

      settings = SettingsRepository();
      await settings.initialize();

      final dbService = DatabaseService();
      await dbService.database;
    } catch (e, stack) {
      debugPrint('App initialization failed: $e');
      debugPrint('Stack trace: $stack');
      settings ??= SettingsRepository();
    }

    runApp(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(settings),
        ],
        child: const ActivityTrackerApp(),
      ),
    );
  }, (error, stack) {
    debugPrint('Uncaught zone error: $error');
    debugPrint('Stack trace: $stack');
  });
}
