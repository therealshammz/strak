import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:activity_tracker/core/providers.dart';
import 'package:activity_tracker/shared/widgets/confetti_overlay.dart';
import 'package:activity_tracker/shared/widgets/fireworks_overlay.dart';

/// How celebrations are displayed when a habit is completed.
enum CelebrationStyle { confetti, fireworks, surprise, none }

/// Riverpod provider for the celebration style setting.
final celebrationStyleProvider = Provider<CelebrationStyle>((ref) {
  final settings = ref.watch(settingsRepositoryProvider);
  final index = settings.celebrationStyleIndex;
  return index >= 0 && index < CelebrationStyle.values.length
      ? CelebrationStyle.values[index]
      : CelebrationStyle.surprise;
});

/// A widget that overlays a particle animation (confetti or fireworks)
/// on top of its child when [trigger] increments.
///
/// Ported from Streak's [CelebrationOverlay], adapted to use Riverpod
/// instead of the `provider` package.
class CelebrationOverlay extends ConsumerStatefulWidget {
  const CelebrationOverlay({super.key, required this.trigger});

  final int trigger;

  @override
  ConsumerState<CelebrationOverlay> createState() => _CelebrationOverlayState();
}

class _CelebrationOverlayState extends ConsumerState<CelebrationOverlay> {
  final _random = math.Random();
  bool _fireworks = false;

  @override
  void initState() {
    super.initState();
    if (widget.trigger > 0) _pick();
  }

  @override
  void didUpdateWidget(CelebrationOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != oldWidget.trigger && widget.trigger > 0) _pick();
  }

  void _pick() {
    final style = ref.read(celebrationStyleProvider);
    _fireworks = style == CelebrationStyle.surprise
        ? _random.nextBool()
        : style == CelebrationStyle.fireworks;
  }

  @override
  Widget build(BuildContext context) {
    final style = ref.watch(celebrationStyleProvider);
    if (style == CelebrationStyle.none) return const SizedBox.shrink();
    return _fireworks
        ? FireworksOverlay(trigger: widget.trigger)
        : ConfettiOverlay(trigger: widget.trigger);
  }
}
