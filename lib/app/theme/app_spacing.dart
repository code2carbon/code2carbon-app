import 'package:flutter/material.dart';

/// Centralized spacing tokens (base 4 px grid).
class AppSpacing {
  AppSpacing._();

  static const double xxs = 4.0;
  static const double xs = 8.0;
  static const double sm = 12.0;
  static const double md = 16.0;
  static const double lg = 20.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;

  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: md,
    vertical: md,
  );

  static const EdgeInsets cardPadding = EdgeInsets.all(md);
  static const EdgeInsets sheetPadding = EdgeInsets.fromLTRB(lg, sm, lg, xl);
}

/// Centralized corner radius tokens.
class AppRadius {
  AppRadius._();

  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
}

/// Standardized subtle animation & transition durations.
class AppDurations {
  AppDurations._();

  static const Duration feedback = Duration(milliseconds: 150);
  static const Duration transition = Duration(milliseconds: 220);
  static const Duration sheet = Duration(milliseconds: 250);
  static const Duration stateChange = Duration(milliseconds: 260);
}

