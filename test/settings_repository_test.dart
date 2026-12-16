import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:activity_tracker/core/providers.dart';
import 'package:activity_tracker/features/settings/providers/settings_repository.dart';
import 'package:activity_tracker/shared/widgets/celebration_overlay.dart';

void main() {
  test('setters persist values and notify listeners', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsRepository();
    await settings.initialize();

    var changes = 0;
    settings.addListener(() => changes++);

    expect(settings.isDarkMode, isTrue);
    expect(settings.pomodoroFocusMinutes, 25);
    expect(settings.celebrationStyleIndex, 0);
    expect(settings.appLock, isFalse);
    expect(settings.autoBackup, 0);

    settings.isDarkMode = false;
    settings.pomodoroFocusMinutes = 50;
    settings.celebrationStyleIndex = 1;
    settings.appLock = true;
    settings.appLockDelay = 30;
    settings.autoBackup = 2;
    settings.autoBackupFolder = '/tmp/strak-backups';
    settings.autoBackupAt = DateTime(2026, 8, 1, 9);

    expect(changes, 8);

    // Let the async preference writes settle, then load a fresh instance.
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final reloaded = SettingsRepository();
    await reloaded.initialize();

    expect(reloaded.isDarkMode, isFalse);
    expect(reloaded.pomodoroFocusMinutes, 50);
    expect(reloaded.celebrationStyleIndex, 1);
    expect(reloaded.appLock, isTrue);
    expect(reloaded.appLockDelay, 30);
    expect(reloaded.autoBackup, 2);
    expect(reloaded.autoBackupFolder, '/tmp/strak-backups');
    expect(reloaded.autoBackupAt, DateTime(2026, 8, 1, 9));
  });

  test('celebration style provider reacts to settings changes', () async {
    SharedPreferences.setMockInitialValues({'celebration_style': 0});
    final settings = SettingsRepository();
    await settings.initialize();

    final container = ProviderContainer(
      overrides: [settingsRepositoryProvider.overrideWith((ref) => settings)],
    );
    addTearDown(container.dispose);

    expect(container.read(celebrationStyleProvider), CelebrationStyle.confetti);

    var notified = 0;
    container.listen(
      celebrationStyleProvider,
      (_, _) => notified++,
      fireImmediately: false,
    );

    settings.celebrationStyleIndex = 1;
    await Future<void>.delayed(Duration.zero);

    expect(
      container.read(celebrationStyleProvider),
      CelebrationStyle.fireworks,
    );
    expect(notified, 1);
  });
}
