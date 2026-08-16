import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:activity_tracker/app.dart';
import 'package:activity_tracker/core/providers.dart';
import 'package:activity_tracker/features/settings/providers/settings_repository.dart';

void main() {
  testWidgets('App renders', (WidgetTester tester) async {
    // Back the shared_preferences platform channel with an in-memory mock,
    // otherwise `SharedPreferences.getInstance()` never completes in tests.
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsRepository();
    await settings.initialize();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(settings),
        ],
        child: const ActivityTrackerApp(),
      ),
    );
    expect(find.text("Today's Focus"), findsOneWidget);
  });
}
