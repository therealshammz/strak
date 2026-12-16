import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import 'package:activity_tracker/core/providers.dart';

class AppLockService {
  const AppLockService._();

  static final _auth = LocalAuthentication();
  static const _channel = MethodChannel('activity_tracker/app_lock');

  static Future<void> setSecure(bool secure) async {
    try {
      await _channel.invokeMethod('setSecure', {'secure': secure});
    } catch (e) {
      debugPrint('App lock secure flag failed: $e');
    }
  }

  static Future<bool> isAvailable() async {
    try {
      if (!await _auth.isDeviceSupported()) return false;
      return await _auth.canCheckBiometrics ||
          (await _auth.getAvailableBiometrics()).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );
    } catch (_) {
      return false;
    }
  }
}

/// True when the app lock must be (re-)authenticated.
///
/// [leftAt] is when the app was last backgrounded, null on a cold start.
/// A [graceSeconds] of 0 (the default) means always ask.
bool appLockNeedsAuth({
  required DateTime? leftAt,
  required int graceSeconds,
  required DateTime now,
}) {
  if (graceSeconds <= 0 || leftAt == null) return true;
  return now.difference(leftAt).inSeconds >= graceSeconds;
}

class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  bool _locked = false;
  bool _asking = false;
  DateTime? _leftAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!ref.read(settingsRepositoryProvider).appLock) return;
      AppLockService.setSecure(true);
      _cover();
      _unlock();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    final settings = ref.read(settingsRepositoryProvider);
    if (!settings.appLock) return;

    if (state == AppLifecycleState.paused) {
      _leftAt = DateTime.now();
      _cover();
      return;
    }
    if (state != AppLifecycleState.resumed || !_locked || _asking) return;

    final ask = appLockNeedsAuth(
      leftAt: _leftAt,
      graceSeconds: settings.appLockDelay,
      now: DateTime.now(),
    );
    if (ask) {
      _unlock();
    } else {
      setState(() => _locked = false);
    }
  }

  void _cover() {
    if (_locked) return;
    setState(() => _locked = true);
  }

  Future<void> _unlock() async {
    if (_asking) return;
    _asking = true;
    final ok = await AppLockService.authenticate('Unlock StraK');
    _asking = false;
    if (!ok || !mounted) return;
    _leftAt = null;
    setState(() => _locked = false);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_locked) Positioned.fill(child: _LockScreen(onUnlock: _unlock)),
      ],
    );
  }
}

class _LockScreen extends StatelessWidget {
  const _LockScreen({required this.onUnlock});

  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.primary.withValues(alpha: 0.12),
              ),
              child: Icon(Icons.fingerprint, size: 42, color: colors.primary),
            ),
            const SizedBox(height: 26),
            Text(
              'App Locked',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 26),
            FilledButton.icon(
              onPressed: onUnlock,
              icon: const Icon(Icons.lock_open, size: 18),
              label: const Text('Unlock'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 26,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
