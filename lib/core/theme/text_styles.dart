import 'package:flutter/material.dart';

/// Text styles following Material Design 3 typography scale
class AppTextStyles {
  // Private constructor to prevent instantiation
  AppTextStyles._();

  // Display styles - Large, attention-grabbing text
  static TextStyle displayLarge = TextStyle(fontFamily: 'Roboto',
    fontSize: 57,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.25,
  );

  static TextStyle displayMedium = TextStyle(fontFamily: 'Roboto',
    fontSize: 45,
    fontWeight: FontWeight.w400,
  );

  static TextStyle displaySmall = TextStyle(fontFamily: 'Roboto',
    fontSize: 36,
    fontWeight: FontWeight.w400,
  );

  // Headline styles - High-emphasis text
  static TextStyle headlineLarge = TextStyle(fontFamily: 'Roboto',
    fontSize: 32,
    fontWeight: FontWeight.w400,
  );

  static TextStyle headlineMedium = TextStyle(fontFamily: 'Roboto',
    fontSize: 28,
    fontWeight: FontWeight.w400,
  );

  static TextStyle headlineSmall = TextStyle(fontFamily: 'Roboto',
    fontSize: 24,
    fontWeight: FontWeight.w400,
  );

  // Title styles - Medium-emphasis text
  static TextStyle titleLarge = TextStyle(fontFamily: 'Roboto',
    fontSize: 22,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );

  static TextStyle titleMedium = TextStyle(fontFamily: 'Roboto',
    fontSize: 16,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.15,
  );

  static TextStyle titleSmall = TextStyle(fontFamily: 'Roboto',
    fontSize: 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
  );

  // Body styles - Regular text
  static TextStyle bodyLarge = TextStyle(fontFamily: 'Roboto',
    fontSize: 16,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.5,
  );

  static TextStyle bodyMedium = TextStyle(fontFamily: 'Roboto',
    fontSize: 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.25,
  );

  static TextStyle bodySmall = TextStyle(fontFamily: 'Roboto',
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.4,
  );

  // Label styles - Buttons, tabs, labels
  static TextStyle labelLarge = TextStyle(fontFamily: 'Roboto',
    fontSize: 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
  );

  static TextStyle labelMedium = TextStyle(fontFamily: 'Roboto',
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.5,
  );

  static TextStyle labelSmall = TextStyle(fontFamily: 'Roboto',
    fontSize: 11,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.5,
  );

  // Custom styles for specific use cases
  static TextStyle currency = TextStyle(fontFamily: 'Roboto',
    fontSize: 24,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    fontFeatures: [const FontFeature.tabularFigures()], // Tabular numbers
  );

  static TextStyle balance = TextStyle(fontFamily: 'Roboto',
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    fontFeatures: [const FontFeature.tabularFigures()],
  );

  static TextStyle transactionAmount = TextStyle(fontFamily: 'Roboto',
    fontSize: 18,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    fontFeatures: [const FontFeature.tabularFigures()],
  );

  static TextStyle customerName = TextStyle(fontFamily: 'Roboto',
    fontSize: 16,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.15,
  );

  static TextStyle customerPhone = TextStyle(fontFamily: 'Roboto',
    fontSize: 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.25,
    fontFeatures: [const FontFeature.tabularFigures()],
  );

  static TextStyle dateText = TextStyle(fontFamily: 'Roboto',
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.4,
  );

  static TextStyle buttonText = TextStyle(fontFamily: 'Roboto',
    fontSize: 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 1.25,
  );

  static TextStyle chipText = TextStyle(fontFamily: 'Roboto',
    fontSize: 13,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.16,
  );
}
