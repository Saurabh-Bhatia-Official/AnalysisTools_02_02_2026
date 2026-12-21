import 'package:flutter/material.dart';

/// Centralized color palette for the AI Resume Analyzer & Career Portal.
abstract final class AppColors {
  // Brand Greens
  static const Color primaryGreen = Color(0xFF078B59);
  static const Color darkGreen = Color(0xFF006B45);
  static const Color lightGreen = Color(0xFFDDF7EC);
  static const Color mintTint = Color(0xFFEBF9F3);

  // Surfaces & Backgrounds
  static const Color background = Color(0xFFF5FBF8);
  static const Color white = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF8FCFA);
  static const Color border = Color(0xFFE0ECE6);
  static const Color borderStrong = Color(0xFFC5DDD2);

  // Typography
  static const Color primaryText = Color(0xFF142B3D);
  static const Color secondaryText = Color(0xFF64748B);
  static const Color mutedText = Color(0xFF94A3B8);

  // Semantic Status Colors
  static const Color success = Color(0xFF078B59);
  static const Color successSurface = Color(0xFFDDF7EC);
  static const Color warning = Color(0xFFD97706);
  static const Color warningSurface = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFDC2626);
  static const Color errorSurface = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF0284C7);
  static const Color infoSurface = Color(0xFFE0F2FE);

  // Brand Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryGreen, darkGreen],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient softSurfaceGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFF0FAF5)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
