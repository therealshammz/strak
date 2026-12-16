import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:convert';
import '../../../../core/providers.dart';
import '../../../../core/database/notification_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/celebration_overlay.dart';
import '../../providers/settings_repository.dart';
import '../../../activities/providers/activity_providers.dart';
import '../../../export/providers/backup_service.dart';
import '../../../import/import_service.dart';
import '../../../security/app_lock.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsRepositoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          _sectionHeader(context, 'Appearance'),
          SwitchListTile(
            title: const Text('Dark Mode'),
            subtitle: const Text('Use dark theme'),
            value: settings.isDarkMode,
            onChanged: (v) {
              setState(() => settings.isDarkMode = v);
            },
          ),
          const Divider(),

          _sectionHeader(context, 'Pomodoro'),
          ListTile(
            title: const Text('Focus Duration'),
            subtitle: Text('${settings.pomodoroFocusMinutes} minutes'),
            trailing: const Icon(Icons.chevron_right, size: 20),
            onTap: () => _editDuration(
              context,
              'Focus Duration',
              settings.pomodoroFocusMinutes,
              (v) {
                setState(() => settings.pomodoroFocusMinutes = v);
              },
            ),
          ),
          ListTile(
            title: const Text('Break Duration'),
            subtitle: Text('${settings.pomodoroBreakMinutes} minutes'),
            trailing: const Icon(Icons.chevron_right, size: 20),
            onTap: () => _editDuration(
              context,
              'Break Duration',
              settings.pomodoroBreakMinutes,
              (v) {
                setState(() => settings.pomodoroBreakMinutes = v);
              },
            ),
          ),
          ListTile(
            title: const Text('Long Break Duration'),
            subtitle: Text('${settings.pomodoroLongBreakMinutes} minutes'),
            trailing: const Icon(Icons.chevron_right, size: 20),
            onTap: () => _editDuration(
              context,
              'Long Break Duration',
              settings.pomodoroLongBreakMinutes,
              (v) {
                setState(() => settings.pomodoroLongBreakMinutes = v);
              },
            ),
          ),
          ListTile(
            title: const Text('Sessions Before Long Break'),
            subtitle: Text('${settings.pomodoroSessionsBeforeBreak} sessions'),
            trailing: const Icon(Icons.chevron_right, size: 20),
            onTap: () => _editNumber(
              context,
              'Sessions',
              settings.pomodoroSessionsBeforeBreak,
              (v) {
                setState(() => settings.pomodoroSessionsBeforeBreak = v);
              },
            ),
          ),
          const Divider(),

          _sectionHeader(context, 'Notifications'),
          SwitchListTile(
            title: const Text('Daily Reminder'),
            subtitle: Text(
              settings.dailyReminderEnabled
                  ? 'Enabled at ${settings.dailyReminderHour.toString().padLeft(2, '0')}:${settings.dailyReminderMinute.toString().padLeft(2, '0')}'
                  : 'Disabled',
            ),
            value: settings.dailyReminderEnabled,
            onChanged: (v) async {
              setState(() => settings.dailyReminderEnabled = v);
              if (v) {
                await NotificationService.requestPermission();
                await NotificationService.scheduleDailySummary(
                  settings.dailyReminderHour,
                  settings.dailyReminderMinute,
                );
              } else {
                await NotificationService.cancelReminder(9999);
              }
            },
          ),
          if (settings.dailyReminderEnabled)
            ListTile(
              title: const Text('Reminder Time'),
              subtitle: Text(
                '${settings.dailyReminderHour.toString().padLeft(2, '0')}:${settings.dailyReminderMinute.toString().padLeft(2, '0')}',
              ),
              trailing: const Icon(Icons.chevron_right, size: 20),
              onTap: () => _pickTime(context, settings),
            ),
          const Divider(),

          _sectionHeader(context, 'Celebration'),
          ListTile(
            title: const Text('Celebration Style'),
            subtitle: Text(_celebrationName(settings.celebrationStyleIndex)),
            trailing: const Icon(Icons.chevron_right, size: 20),
            onTap: () => _pickCelebration(context, settings),
          ),
          const Divider(),

          _sectionHeader(context, 'Security'),
          SwitchListTile(
            title: const Text('App Lock'),
            subtitle: const Text('Require biometrics to open the app'),
            value: settings.appLock,
            onChanged: (v) async {
              if (v) {
                final available = await AppLockService.isAvailable();
                if (!available && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Biometrics are not available on this device',
                      ),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                  return;
                }
              }
              setState(() => settings.appLock = v);
              AppLockService.setSecure(v);
            },
          ),
          if (settings.appLock)
            ListTile(
              title: const Text('Lock After Leaving App'),
              subtitle: Text(_graceLabel(settings.appLockDelay)),
              trailing: const Icon(Icons.chevron_right, size: 20),
              onTap: () => _pickGrace(context, settings),
            ),
          const Divider(),

          _sectionHeader(context, 'Data'),
          ListTile(
            leading: const Icon(Icons.schedule, size: 22),
            title: const Text('Automatic Backup'),
            subtitle: Text(_autoBackupSummary(settings)),
            trailing: const Icon(Icons.chevron_right, size: 20),
            onTap: () => _pickAutoBackup(context, settings),
          ),
          if (settings.autoBackup > 0)
            ListTile(
              leading: const Icon(Icons.folder_outlined, size: 22),
              title: const Text('Backup Folder'),
              subtitle: Text(
                settings.autoBackupFolder.isEmpty
                    ? 'App documents folder'
                    : settings.autoBackupFolder,
              ),
              trailing: const Icon(Icons.chevron_right, size: 20),
              onTap: () => _pickBackupFolder(context, settings),
            ),
          ListTile(
            leading: const Icon(Icons.download_outlined, size: 22),
            title: const Text('Import from Another App'),
            subtitle: const Text('Loop Habit Tracker, HabitKit, Habitica, CSV'),
            onTap: () async {
              final habits = ref.read(habitRepositoryProvider);
              try {
                final outcome = await ImportService.pickAndParse();
                if (outcome == null) return;
                for (final habit in outcome.habits) {
                  await habits.create(habit);
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Imported ${outcome.habits.length} habits '
                        '(${outcome.entries} entries) from ${outcome.source}',
                      ),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Import failed: $e'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.restore_outlined, size: 22),
            title: const Text('Restore Backup'),
            subtitle: const Text('Restore from a StraK backup file'),
            onTap: () async {
              final backup = ref.read(backupServiceProvider);
              try {
                final data = await BackupService.read();
                await backup.restore(data);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Restored ${data.habits.length} habits'
                        '${data.skipped > 0 ? ' (${data.skipped} skipped)' : ''}',
                      ),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Restore failed: $e'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.upload_file, size: 22),
            title: const Text('Export to CSV'),
            subtitle: const Text('Export all data as CSV file'),
            onTap: () async {
              final exportService = ref.read(exportServiceProvider);
              await exportService.exportCSV();
            },
          ),
          ListTile(
            leading: const Icon(Icons.backup_outlined, size: 22),
            title: const Text('Backup Data'),
            subtitle: const Text('Export complete backup'),
            onTap: () async {
              final exportService = ref.read(exportServiceProvider);
              await exportService.createBackup();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Backup created. Share to save.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.save_alt_outlined, size: 22),
            title: const Text('Save Backup to Device'),
            subtitle: const Text('Save backup JSON to downloads folder'),
            onTap: () => _saveBackupToDevice(context),
          ),
          const Divider(),

          _sectionHeader(context, 'Categories'),
          ListTile(
            leading: const Icon(Icons.category_outlined, size: 22),
            title: const Text('Manage Categories'),
            subtitle: const Text('Add, edit, or remove categories'),
            trailing: const Icon(Icons.chevron_right, size: 20),
            onTap: () => _showCategoryManager(context),
          ),
          const Divider(),

          _sectionHeader(context, 'Danger Zone'),
          ListTile(
            leading: Icon(
              Icons.delete_forever,
              color: AppColors.error,
              size: 22,
            ),
            title: Text(
              'Reset All Statistics',
              style: TextStyle(color: AppColors.error),
            ),
            subtitle: const Text('This cannot be undone'),
            onTap: () => _confirmReset(context),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }

  String _celebrationName(int index) {
    const names = ['Confetti', 'Fireworks', 'Surprise', 'None'];
    return names[index.clamp(0, names.length - 1)];
  }

  String _graceLabel(int seconds) {
    if (seconds <= 0) return 'Immediately';
    if (seconds < 60) return '$seconds seconds';
    return '${seconds ~/ 60} minute${seconds >= 120 ? 's' : ''}';
  }

  String _autoBackupSummary(SettingsRepository settings) {
    final cadence = settings.autoBackup;
    if (cadence == 0) return 'Off';
    final mode = cadence == 1 ? 'Daily' : 'Weekly';
    final last = settings.autoBackupAt;
    if (last == null) return mode;
    final stamp =
        '${last.year}-${last.month.toString().padLeft(2, '0')}-${last.day.toString().padLeft(2, '0')}';
    return '$mode · last $stamp';
  }

  Future<void> _pickAutoBackup(
    BuildContext context,
    SettingsRepository settings,
  ) async {
    const names = ['Off', 'Daily', 'Weekly'];
    final selected = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Automatic Backup'),
        children: [
          for (var i = 0; i < names.length; i++)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, i),
              child: Row(
                children: [
                  Icon(
                    i == settings.autoBackup
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Text(names[i]),
                ],
              ),
            ),
        ],
      ),
    );
    if (selected == null) return;
    setState(() => settings.autoBackup = selected);
    if (selected == 0) return;
    final path = await ref
        .read(backupServiceProvider)
        .runAutoIfDue(settings, force: true);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            path == null
                ? 'Automatic backup could not be written'
                : 'Backup saved to $path',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _pickBackupFolder(
    BuildContext context,
    SettingsRepository settings,
  ) async {
    final folder = await BackupService.pickBackupFolder();
    if (folder == null) return;
    if (folder.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('That folder is not writable'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }
    setState(() => settings.autoBackupFolder = folder);
  }

  Future<void> _pickCelebration(
    BuildContext context,
    SettingsRepository settings,
  ) async {
    const names = ['Confetti', 'Fireworks', 'Surprise', 'None'];
    final selected = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Celebration Style'),
        children: [
          for (var i = 0; i < names.length; i++)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, i),
              child: Row(
                children: [
                  Icon(
                    i == settings.celebrationStyleIndex
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Text(names[i]),
                ],
              ),
            ),
        ],
      ),
    );
    if (selected != null) {
      setState(() => settings.celebrationStyleIndex = selected);
      ref.invalidate(celebrationStyleProvider);
    }
  }

  Future<void> _pickGrace(
    BuildContext context,
    SettingsRepository settings,
  ) async {
    const choices = [0, 30, 60, 300];
    final selected = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Lock After Leaving App'),
        children: [
          for (final choice in choices)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, choice),
              child: Row(
                children: [
                  Icon(
                    choice == settings.appLockDelay
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Text(_graceLabel(choice)),
                ],
              ),
            ),
        ],
      ),
    );
    if (selected != null) {
      setState(() => settings.appLockDelay = selected);
    }
  }

  Future<void> _editDuration(
    BuildContext context,
    String title,
    int current,
    Function(int) onSave,
  ) async {
    final controller = TextEditingController(text: current.toString());
    final result = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(suffixText: 'minutes'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final value = int.tryParse(controller.text);
              if (value != null && value > 0) Navigator.pop(context, value);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != null) onSave(result);
  }

  Future<void> _editNumber(
    BuildContext context,
    String title,
    int current,
    Function(int) onSave,
  ) async {
    final controller = TextEditingController(text: current.toString());
    final result = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final value = int.tryParse(controller.text);
              if (value != null && value > 0) Navigator.pop(context, value);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != null) onSave(result);
  }

  Future<void> _pickTime(
    BuildContext context,
    SettingsRepository settings,
  ) async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: settings.dailyReminderHour,
        minute: settings.dailyReminderMinute,
      ),
    );
    if (time != null) {
      setState(() {
        settings.dailyReminderHour = time.hour;
        settings.dailyReminderMinute = time.minute;
      });
      await NotificationService.scheduleDailySummary(time.hour, time.minute);
    }
  }

  Future<void> _saveBackupToDevice(BuildContext context) async {
    try {
      final exportService = ref.read(exportServiceProvider);
      final backup = await exportService.createBackup();

      final dir = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final file = File('${dir.path}/activity_tracker_backup_$timestamp.json');
      await file.writeAsString(json.encode(backup));

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Backup saved to: ${file.path}'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Backup failed: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showCategoryManager(BuildContext context) {
    final repo = ref.read(categoryRepositoryProvider);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        expand: false,
        builder: (context, controller) {
          return StatefulBuilder(
            builder: (context, setSheetState) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Text(
                        'Categories',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () async {
                          final nameController = TextEditingController();
                          final name = await showDialog<String>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('New Category'),
                              content: TextField(
                                controller: nameController,
                                autofocus: true,
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(
                                    context,
                                    nameController.text,
                                  ),
                                  child: const Text('Add'),
                                ),
                              ],
                            ),
                          );
                          if (name != null && name.isNotEmpty) {
                            await repo.create(name);
                            setSheetState(() {});
                          }
                        },
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: FutureBuilder(
                    future: repo.getAll(),
                    builder: (context, snapshot) {
                      final categories = snapshot.data ?? [];
                      return ListView.builder(
                        controller: controller,
                        itemCount: categories.length,
                        itemBuilder: (context, index) {
                          final cat = categories[index];
                          return ListTile(
                            title: Text(cat.name),
                            trailing: cat.isDefault
                                ? const Chip(
                                    label: Text(
                                      'Default',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  )
                                : IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 20,
                                    ),
                                    onPressed: () async {
                                      try {
                                        await repo.delete(cat.id);
                                        setSheetState(() {});
                                      } catch (e) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                e.toString().replaceFirst(
                                                  'Exception: ',
                                                  '',
                                                ),
                                              ),
                                              behavior:
                                                  SnackBarBehavior.floating,
                                            ),
                                          );
                                        }
                                      }
                                    },
                                  ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _confirmReset(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Statistics'),
        content: const Text(
          'This will permanently delete all completions, timer sessions, and habit check-ins. '
          'Activities and habits will be kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final dbService = ref.read(databaseServiceProvider);
              await dbService.resetStatistics();

              ref.invalidate(activityListProvider);
              ref.invalidate(todayActivitiesProvider);
              ref.invalidate(todayCompletionCountProvider);
              ref.invalidate(completionListProvider);
              ref.invalidate(overdueActivitiesProvider);

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Statistics reset'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            child: Text('Reset', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}
