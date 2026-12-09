import 'package:flutter/material.dart';

/// CarbonTrack Brand Color Palette — Restrained Sustainability Design System.
class AppColors {
  // Primary Palette (Forest Sustainability Green)
  static const Color primary = Color(0xFF176B45);
  static const Color primaryHover = Color(0xFF135C3B);
  static const Color primaryDark = Color(0xFF115237);
  static const Color primaryForest = Color(0xFF115237);
  static const Color primaryLight = Color(0xFFEAF5EE);
  static const Color primaryMint = Color(0xFFEAF5EE);
  static const Color primaryAccent = Color(0xFF21865B);

  // Secondary & Informational Accent
  static const Color secondary = Color(0xFF3979B9);
  static const Color secondaryHover = Color(0xFF2D659C);
  static const Color secondaryDark = Color(0xFF235180);
  static const Color secondaryLight = Color(0xFFEBF3FA);

  // Assistant Accent (Restrained Botanical Teal-Green)
  static const Color aiIndigo = Color(0xFF1F6E58);
  static const Color aiViolet = Color(0xFF176B45);
  static const Color aiLight = Color(0xFFEAF5EE);

  // Neutrals & Surfaces
  static const Color dark = Color(0xFF17231D);
  static const Color darkSlate = Color(0xFF24342C);
  static const Color textPrimary = Color(0xFF17231D);
  static const Color textSecondary = Color(0xFF69766E);
  static const Color textMuted = Color(0xFF7D8A82);
  static const Color lightBg = Color(0xFFF7F9F7);
  static const Color surfaceSubtle = Color(0xFFEEF3EF);
  static const Color cardBg = Colors.white;
  static const Color borderSubtle = Color(0xFFE5EBE6);
  static const Color borderDivider = Color(0xFFEDF2EE);

  // Carbon Scopes & Offsets (Chart & Ledger Differentiation)
  static const Color scope1 = Color(0xFFC85A17); // Direct Combustion Amber-Orange
  static const Color scope1Light = Color(0xFFFDF2EB);
  static const Color scope2 = Color(0xFF3979B9); // Purchased Electricity Blue
  static const Color scope2Light = Color(0xFFEBF3FA);
  static const Color scope3 = Color(0xFF6B53A6); // Value Chain Muted Violet
  static const Color scope3Light = Color(0xFFF2EFF9);
  static const Color offset = Color(0xFF21865B); // Clean Offset & Sink Green
  static const Color offsetLight = Color(0xFFEAF5EE);

  // Semantic Status Colors
  static const Color success = Color(0xFF21865B);
  static const Color warning = Color(0xFFD99A35);
  static const Color error = Color(0xFFD9534F);
  static const Color info = Color(0xFF3979B9);

  // Restrained Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, primaryDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroGreenGradient = LinearGradient(
    colors: [primaryDark, primary, primaryAccent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient aiGradient = LinearGradient(
    colors: [aiIndigo, primaryDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGlowGradient = LinearGradient(
    colors: [primaryLight, Colors.white],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
