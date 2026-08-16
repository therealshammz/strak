import 'package:flutter/material.dart';

class AppColors {
  static const Color primaryLight = Color(0xFF5B6ABF);
  static const Color primaryDark = Color(0xFF9BA4D4);
  static const Color secondaryLight = Color(0xFF7C6BC4);
  static const Color secondaryDark = Color(0xFFB0A4E0);

  static const Color success = Color(0xFF34C759);
  static const Color warning = Color(0xFFFF9F0A);
  static const Color error = Color(0xFFFF3B30);
  static const Color info = Color(0xFF5AC8FA);

  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceDark = Color(0xFF1C1C2E);

  static const Color backgroundLight = Color(0xFFF5F5F7);
  static const Color backgroundDark = Color(0xFF0F0F1A);

  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color cardDark = Color(0xFF1C1C2E);

  static const Color textPrimaryLight = Color(0xFF1D1D1F);
  static const Color textPrimaryDark = Color(0xFFF5F5F7);

  static const Color textSecondaryLight = Color(0xFF86868B);
  static const Color textSecondaryDark = Color(0xFFA1A1A6);

  static const Color borderLight = Color(0xFFE5E5EA);
  static const Color borderDark = Color(0xFF2C2C3E);

  static Color getProcrastinationColor(double score) {
    if (score <= 25) return const Color(0xFF34C759);
    if (score <= 50) return const Color(0xFFFF9F0A);
    if (score <= 75) return const Color(0xFFFF9500);
    return const Color(0xFFFF3B30);
  }

  static Color getCategoryColor(int index) {
    const colors = [
      Color(0xFF5B6ABF),
      Color(0xFF7C6BC4),
      Color(0xFFD45D79),
      Color(0xFFE8634A),
      Color(0xFFFF9F0A),
      Color(0xFFFFCC02),
      Color(0xFF34C759),
      Color(0xFF5AC8FA),
      Color(0xFF007AFF),
      Color(0xFF8AC185),
    ];
    return colors[index % colors.length];
  }

  static Color getPriorityColor(dynamic priority) {
    switch (priority) {
      case 0:
        return const Color(0xFF5AC8FA);
      case 1:
        return const Color(0xFFFF9F0A);
      case 2:
        return const Color(0xFFFF6B35);
      case 3:
        return const Color(0xFFFF3B30);
      default:
        return const Color(0xFF86868B);
    }
  }
}
