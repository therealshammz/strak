import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:activity_tracker/core/providers.dart';
import 'package:activity_tracker/features/settings/providers/settings_repository.dart';
import 'package:activity_tracker/shared/widgets/celebration_overlay.dart';
import 'package:activity_tracker/shared/widgets/confetti_overlay.dart';
import 'package:activity_tracker/shared/widgets/fireworks_overlay.dart';

Future<SettingsRepository> _settings(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  final repo = SettingsRepository();
  await repo.initialize();
  return repo;
}

Future<void> _pump(
  WidgetTester tester,
  SettingsRepository settings,
  int trigger,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [settingsRepositoryProvider.overrideWith((ref) => settings)],
      child: MaterialApp(home: CelebrationOverlay(trigger: trigger)),
    ),
  );
  await tester.pump(const Duration(milliseconds: 16));
}

void main() {
  testWidgets('confetti is the default', (tester) async {
    final settings = await _settings({});
    await _pump(tester, settings, 1);

    expect(find.byType(ConfettiOverlay), findsOneWidget);
    expect(find.byType(FireworksOverlay), findsNothing);
  });

  testWidgets('the setting picks fireworks over confetti', (tester) async {
    final settings = await _settings({'celebration_style': 1});
    await _pump(tester, settings, 1);

    expect(find.byType(FireworksOverlay), findsOneWidget);
    expect(find.byType(ConfettiOverlay), findsNothing);
  });

  testWidgets('none shows no overlay', (tester) async {
    final settings = await _settings({'celebration_style': 3});
    await _pump(tester, settings, 1);

    expect(find.byType(FireworksOverlay), findsNothing);
    expect(find.byType(ConfettiOverlay), findsNothing);
  });

  testWidgets('trigger 0 keeps the animation idle and keeps the widget', (
    tester,
  ) async {
    final settings = await _settings({});
    await _pump(tester, settings, 0);

    final confetti = tester.widget<ConfettiOverlay>(
      find.byType(ConfettiOverlay),
    );
    expect(confetti.trigger, 0);
  });
}
