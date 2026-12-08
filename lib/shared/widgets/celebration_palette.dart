import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:activity_tracker/core/theme/habit_colors.dart';

/// Picks a celebration color from the habit palette, adjusted for the
/// current theme brightness so particles are always visible.
Color celebrationColor(math.Random random, Brightness brightness) {
  final base = HabitColors.all[random.nextInt(HabitColors.all.length)];
  final hsl = HSLColor.fromColor(base);
  final lightness = brightness == Brightness.dark
      ? hsl.lightness.clamp(0.52, 0.78)
      : hsl.lightness.clamp(0.30, 0.48);
  return hsl
      .withSaturation(math.max(hsl.saturation, 0.62))
      .withLightness(lightness)
      .toColor();
}
