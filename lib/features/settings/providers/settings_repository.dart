import 'package:shared_preferences/shared_preferences.dart';

class SettingsRepository {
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

  late SharedPreferences _prefs;

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  bool get isDarkMode => _prefs.getBool(_darkModeKey) ?? true;
  set isDarkMode(bool value) => _prefs.setBool(_darkModeKey, value);

  int get themeIndex => _prefs.getInt(_themeKey) ?? 0;
  set themeIndex(int value) => _prefs.setInt(_themeKey, value);

  int get dailyReminderHour => _prefs.getInt(_dailyReminderHourKey) ?? 9;
  set dailyReminderHour(int value) =>
      _prefs.setInt(_dailyReminderHourKey, value);

  int get dailyReminderMinute => _prefs.getInt(_dailyReminderMinuteKey) ?? 0;
  set dailyReminderMinute(int value) =>
      _prefs.setInt(_dailyReminderMinuteKey, value);

  bool get dailyReminderEnabled =>
      _prefs.getBool(_dailyReminderEnabledKey) ?? false;
  set dailyReminderEnabled(bool value) =>
      _prefs.setBool(_dailyReminderEnabledKey, value);

  int get pomodoroFocusMinutes => _prefs.getInt(_pomodoroFocusKey) ?? 25;
  set pomodoroFocusMinutes(int value) =>
      _prefs.setInt(_pomodoroFocusKey, value);

  int get pomodoroBreakMinutes => _prefs.getInt(_pomodoroBreakKey) ?? 5;
  set pomodoroBreakMinutes(int value) =>
      _prefs.setInt(_pomodoroBreakKey, value);

  int get pomodoroLongBreakMinutes =>
      _prefs.getInt(_pomodoroLongBreakKey) ?? 15;
  set pomodoroLongBreakMinutes(int value) =>
      _prefs.setInt(_pomodoroLongBreakKey, value);

  int get pomodoroSessionsBeforeBreak =>
      _prefs.getInt(_pomodoroSessionsKey) ?? 4;
  set pomodoroSessionsBeforeBreak(int value) =>
      _prefs.setInt(_pomodoroSessionsKey, value);

  int get celebrationStyleIndex => _prefs.getInt(_celebrationStyleKey) ?? 0;
  set celebrationStyleIndex(int value) =>
      _prefs.setInt(_celebrationStyleKey, value);
}
