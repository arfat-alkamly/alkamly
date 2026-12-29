import 'package:flutter/material.dart';

/// App color constants following Material Design 3 guidelines for Alkamly
class AppColors {
  AppColors._();

  // Primary Brand Colors (#0B2E46 primary dark)
  static const Color primary = Color(0xFF0B2E46);
  static const Color primaryLight = Color(0xFF174B6E);
  static const Color primaryDark = Color(0xFF071E2E);

  // Accent / Secondary Colors (#0284C7 accent)
  static const Color accent = Color(0xFF0284C7);
  static const Color secondary = accent;
  static const Color secondaryLight = Color(0xFF38BDF8);
  static const Color secondaryDark = Color(0xFF0369A1);

  // Semantic Colors
  // Green = payments / credit received; Red = debt / due
  static const Color success = Color(0xFF16A34A);
  static const Color successLight = Color(0xFF22C55E);
  static const Color error = Color(0xFFDC2626);
  static const Color errorLight = Color(0xFFEF4444);
  static const Color warning = Color(0xFFD97706);
  static const Color info = Color(0xFF0284C7);

  // Domain Aliases
  static const Color payment = success;
  static const Color debt = error;
  static const Color credit = error; // You Gave / إضافة دين (Red)
  static const Color debit = success; // You Got / تسجيل سداد (Green)

  // Background & Surface Colors
  static const Color backgroundLight = Color(0xFFF7FAFC);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceVariantLight = Color(0xFFEEF3F8);

  static const Color backgroundDark = Color(0xFF0A141D);
  static const Color surfaceDark = Color(0xFF122130);
  static const Color surfaceVariantDark = Color(0xFF1A2D40);

  // Text Colors
  static const Color textPrimaryLight = Color(0xFF0F172A);
  static const Color textSecondaryLight = Color(0xFF475569);
  static const Color textDisabledLight = Color(0xFF94A3B8);

  static const Color textPrimaryDark = Color(0xFFF1F5F9);
  static const Color textSecondaryDark = Color(0xFF94A3B8);
  static const Color textDisabledDark = Color(0xFF64748B);

  // Divider / Outline Colors
  static const Color dividerLight = Color(0xFFE2E8F0);
  static const Color dividerDark = Color(0xFF243B53);

  // Card Colors
  static const Color cardLight = surfaceLight;
  static const Color cardDark = surfaceDark;

  // Shadow & Overlay
  static const Color shadowLight = Color(0x140B2E46);
  static const Color shadowDark = Color(0x40000000);
  static const Color overlay = Color(0x33000000);

  // Currency Color
  static const Color currency = accent;

  // Chart Colors
  static const List<Color> chartColors = [
    Color(0xFF0284C7),
    Color(0xFF0B2E46),
    Color(0xFF16A34A),
    Color(0xFFDC2626),
    Color(0xFFD97706),
    Color(0xFF0891B2),
    Color(0xFF6366F1),
    Color(0xFF64748B),
  ];
}
