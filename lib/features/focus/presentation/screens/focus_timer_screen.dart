import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:activity_tracker/features/focus/providers/focus_providers.dart';
import 'package:activity_tracker/core/providers.dart';
import 'package:activity_tracker/core/theme/app_colors.dart';

class FocusTimerScreen extends ConsumerStatefulWidget {
  final String sessionId;

  const FocusTimerScreen({super.key, required this.sessionId});

  @override
  ConsumerState<FocusTimerScreen> createState() => _FocusTimerScreenState();
}

class _FocusTimerScreenState extends ConsumerState<FocusTimerScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  Timer? _timer;
  int _remainingSeconds = 0;
  bool _isRunning = false;
  bool _isBreak = false;
  int _targetSeconds = 0;
  int _breakSeconds = 0;
  int _totalSeconds = 0;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );
    _loadSession();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadSession() async {
    final repo = ref.read(focusSessionRepositoryProvider);
    final session = await repo.getById(widget.sessionId);
    if (session == null) {
      if (mounted) context.pop();
      return;
    }

    setState(() {
      _targetSeconds = session.targetMinutes * 60;
      _remainingSeconds = _targetSeconds;
      _totalSeconds = session.seconds;
    });

    // Load break settings from habit if available
    if (session.habitId.isNotEmpty) {
      final habitRepo = ref.read(habitRepositoryProvider);
      final habit = await habitRepo.getById(session.habitId);
      if (habit != null) {
        setState(() {
          _breakSeconds = habit.focusBreakMinutes > 0
              ? habit.focusBreakMinutes * 60
              : 5 * 60;
        });
      }
    } else {
      setState(() {
        _breakSeconds = 5 * 60;
      });
    }
  }

  void _startTimer() {
    setState(() => _isRunning = true);
    _animationController.repeat(reverse: true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_remainingSeconds > 0) {
          _remainingSeconds--;
          _totalSeconds++;
        } else {
          if (!_isBreak && _breakSeconds > 0) {
            // Switch to break
            setState(() {
              _isBreak = true;
              _remainingSeconds = _breakSeconds;
            });
          } else {
            // Session complete
            _completeSession();
          }
        }
      });
    });
  }

  void _pauseTimer() {
    setState(() => _isRunning = false);
    _timer?.cancel();
    _animationController.stop();
  }

  void _resetTimer() {
    setState(() {
      _isRunning = false;
      _isBreak = false;
      _remainingSeconds = _targetSeconds;
      _totalSeconds = 0;
    });
    _timer?.cancel();
    _animationController.stop();
  }

  Future<void> _completeSession() async {
    _timer?.cancel();
    _animationController.stop();
    setState(() => _isRunning = false);

    final repo = ref.read(focusSessionRepositoryProvider);
    await repo.updateSeconds(widget.sessionId, _totalSeconds, completed: true);
    ref.invalidate(focusSessionsProvider);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Focus session completed!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.pop();
    }
  }

  String _formatTime(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final progress = _targetSeconds > 0
        ? 1.0 - (_remainingSeconds / _targetSeconds)
        : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isBreak ? 'Break Time' : 'Focus Session'),
        actions: [
          if (_isRunning)
            IconButton(
              icon: const Icon(Icons.pause),
              onPressed: _pauseTimer,
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _resetTimer,
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Timer display
            Text(
              _formatTime(_remainingSeconds),
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 64,
                    color: _isBreak ? Colors.blue : AppColors.primaryLight,
                  ),
            ),
            const SizedBox(height: 16),
            Text(
              _isBreak ? 'Break time!' : 'Focus time',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 32),

            // Progress indicator
            SizedBox(
              width: 200,
              height: 200,
              child: CustomPaint(
                painter: _TimerPainter(
                  progress: progress,
                  color: _isBreak ? Colors.blue : AppColors.primaryLight,
                ),
                child: Center(
                  child: Text(
                    '${(_remainingSeconds ~/ 60)}:${(_remainingSeconds % 60).toString().padLeft(2, '0')}',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Start/Pause button
            FilledButton.icon(
              onPressed: _isRunning ? _pauseTimer : _startTimer,
              icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
              label: Text(_isRunning ? 'Pause' : 'Start'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 56),
                backgroundColor: _isBreak ? Colors.blue : AppColors.primaryLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimerPainter extends CustomPainter {
  final double progress;
  final Color color;

  _TimerPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 8;

    // Background circle
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = color.withValues(alpha: 0.1),
    );

    // Progress arc
    final startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progress;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      Paint()
        ..color = color
        ..strokeWidth = 8
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _TimerPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
