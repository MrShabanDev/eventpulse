import 'package:flutter/material.dart';

/// EventPulse design tokens — colors.
///
/// NOTE: The supplied Google Drive design file could not be accessed from
/// the build environment (see docs/ANALYSIS.md). This palette was chosen
/// as a professional event/ticketing identity (deep indigo + warm amber)
/// and is centralized here so it can be matched to the reference design
/// by changing values in this single file.
class AppColors {
  AppColors._();

  // Brand
  static const Color primary = Color(0xFF5B4BDB);
  static const Color primaryDark = Color(0xFF3D2FB8);
  static const Color primaryLight = Color(0xFF8B7FF0);
  static const Color primarySoft = Color(0xFFEEEBFF);

  static const Color accent = Color(0xFFF59E0B);
  static const Color accentSoft = Color(0xFFFEF3E2);

  // Semantic
  static const Color success = Color(0xFF10B981);
  static const Color successSoft = Color(0xFFE6F7F0);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningSoft = Color(0xFFFEF3E2);
  static const Color error = Color(0xFFEF4444);
  static const Color errorSoft = Color(0xFFFDECEC);
  static const Color info = Color(0xFF3B82F6);
  static const Color infoSoft = Color(0xFFEBF2FE);

  // Neutrals
  static const Color background = Color(0xFFF6F7FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF1F2F8);
  static const Color textPrimary = Color(0xFF1A1B2E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);
  static const Color border = Color(0xFFE5E7EB);
  static const Color divider = Color(0xFFECEEF3);

  // Event status
  static const Color statusDraft = Color(0xFF6B7280);
  static const Color statusPending = Color(0xFFF59E0B);
  static const Color statusApproved = Color(0xFF10B981);
  static const Color statusRejected = Color(0xFFEF4444);
  static const Color statusCancelled = Color(0xFF374151);

  /// Brand gradient used for headers, hero cards and primary buttons.
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6D5DF6), Color(0xFF3D2FB8)],
  );

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF6D5DF6), Color(0xFF4A3FD1), Color(0xFF2E2491)],
  );
}
