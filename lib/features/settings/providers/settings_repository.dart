import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsRepository extends ChangeNotifier {
  static const _darkModeKey = 'dark_mode';
  static const _themeKey = 'theme_index';
  static const _dailyReminderHourKey = 'daily_reminder_hour';
  static const _dailyReminderMinuteKey = 'daily_reminder_minute';
  static const _dailyReminderEnabledKey = 'daily_reminder_enabled';
  static const _pomodoroFocusKey = 'pomodoro_focus_minutes';
  static const _pomodoroBreakKey = 'pomodoro_break_minutes';
  static const _pomodoroLongBreakKey = 'pomodoro_long_break_minutes';
  static const _pomodoroSessionsKey = 'pomodoro_sessions_before_break';
  static const _celebrationStyleKey = 'celebration_style';
  static const _appLockKey = 'app_lock';
  static const _appLockDelayKey = 'app_lock_delay';
  static const _autoBackupKey = 'auto_backup';
  static const _autoBackupFolderKey = 'auto_backup_folder';
  static const _autoBackupAtKey = 'auto_backup_at';

  late SharedPreferences _prefs;

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  bool get isDarkMode => _prefs.getBool(_darkModeKey) ?? true;
  set isDarkMode(bool value) {
    _prefs.setBool(_darkModeKey, value);
    notifyListeners();
  }

  int get themeIndex => _prefs.getInt(_themeKey) ?? 0;
  set themeIndex(int value) {
    _prefs.setInt(_themeKey, value);
    notifyListeners();
  }

  int get dailyReminderHour => _prefs.getInt(_dailyReminderHourKey) ?? 9;
  set dailyReminderHour(int value) {
    _prefs.setInt(_dailyReminderHourKey, value);
    notifyListeners();
  }

  int get dailyReminderMinute => _prefs.getInt(_dailyReminderMinuteKey) ?? 0;
  set dailyReminderMinute(int value) {
    _prefs.setInt(_dailyReminderMinuteKey, value);
    notifyListeners();
  }

  bool get dailyReminderEnabled =>
      _prefs.getBool(_dailyReminderEnabledKey) ?? false;
  set dailyReminderEnabled(bool value) {
    _prefs.setBool(_dailyReminderEnabledKey, value);
    notifyListeners();
  }

  int get pomodoroFocusMinutes => _prefs.getInt(_pomodoroFocusKey) ?? 25;
  set pomodoroFocusMinutes(int value) {
    _prefs.setInt(_pomodoroFocusKey, value);
    notifyListeners();
  }

  int get pomodoroBreakMinutes => _prefs.getInt(_pomodoroBreakKey) ?? 5;
  set pomodoroBreakMinutes(int value) {
    _prefs.setInt(_pomodoroBreakKey, value);
    notifyListeners();
  }

  int get pomodoroLongBreakMinutes =>
      _prefs.getInt(_pomodoroLongBreakKey) ?? 15;
  set pomodoroLongBreakMinutes(int value) {
    _prefs.setInt(_pomodoroLongBreakKey, value);
    notifyListeners();
  }

  int get pomodoroSessionsBeforeBreak =>
      _prefs.getInt(_pomodoroSessionsKey) ?? 4;
  set pomodoroSessionsBeforeBreak(int value) {
    _prefs.setInt(_pomodoroSessionsKey, value);
    notifyListeners();
  }

  int get celebrationStyleIndex => _prefs.getInt(_celebrationStyleKey) ?? 0;
  set celebrationStyleIndex(int value) {
    _prefs.setInt(_celebrationStyleKey, value);
    notifyListeners();
  }

  bool get appLock => _prefs.getBool(_appLockKey) ?? false;
  set appLock(bool value) {
    _prefs.setBool(_appLockKey, value);
    notifyListeners();
  }

  /// Grace period in seconds before the app asks for biometrics again.
  int get appLockDelay => _prefs.getInt(_appLockDelayKey) ?? 0;
  set appLockDelay(int value) {
    _prefs.setInt(_appLockDelayKey, value);
    notifyListeners();
  }

  /// Automatic backup cadence: 0 = off, 1 = daily, 2 = weekly.
  int get autoBackup => _prefs.getInt(_autoBackupKey) ?? 0;
  set autoBackup(int value) {
    _prefs.setInt(_autoBackupKey, value);
    notifyListeners();
  }

  String get autoBackupFolder => _prefs.getString(_autoBackupFolderKey) ?? '';
  set autoBackupFolder(String value) {
    _prefs.setString(_autoBackupFolderKey, value);
    notifyListeners();
  }

  DateTime? get autoBackupAt {
    final raw = _prefs.getString(_autoBackupAtKey);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  set autoBackupAt(DateTime? value) {
    if (value == null) {
      _prefs.remove(_autoBackupAtKey);
    } else {
      _prefs.setString(_autoBackupAtKey, value.toIso8601String());
    }
    notifyListeners();
  }
}
