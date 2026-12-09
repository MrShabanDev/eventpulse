import 'package:flutter/material.dart';

/// EventPulse design tokens — Batch 1 master palette (verified against
/// EventPulse_Batch1_widgets.json + EventPulse_Batch01_FINAL_tokens.json).
///
/// Abyss #012F34 · Deep Teal #024A4B · Teal #067269 · Emerald #06BD9B ·
/// Aqua Mint #49E3C7 · Mint #7AF8C5 · Pale Mint #9CFBDF · Mist #F2FCFA ·
/// White #FFFFFF
class AppColors {
  AppColors._();

  // ── Batch 1 palette ────────────────────────────────────────────────
  static const Color abyss = Color(0xFF012F34);
  static const Color deepTeal = Color(0xFF024A4B);
  static const Color teal = Color(0xFF067269);
  static const Color emerald = Color(0xFF06BD9B);
  static const Color aquaMint = Color(0xFF49E3C7);
  static const Color mint = Color(0xFF7AF8C5);
  static const Color paleMint = Color(0xFF9CFBDF);
  static const Color mist = Color(0xFFF2FCFA);
  static const Color white = Color(0xFFFFFFFF);

  // ── Semantic aliases (Batch 1 hierarchy) ───────────────────────────
  static const Color primary = teal;
  static const Color primaryDark = deepTeal;
  static const Color primaryLight = aquaMint;
  static const Color primarySoft = mist;

  static const Color accent = emerald;
  static const Color accentSoft = Color(0xFFE6FBF5);

  static const Color success = emerald;
  static const Color successSoft = Color(0xFFE6FBF5);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningSoft = Color(0xFFFEF3E2);
  static const Color error = Color(0xFFDC2626);
  static const Color errorSoft = Color(0xFFFDECEC);
  static const Color info = teal;
  static const Color infoSoft = mist;

  // ── Surfaces / text ────────────────────────────────────────────────
  static const Color background = mist;
  static const Color surface = white;
  static const Color surfaceMuted = Color(0xFFEAF6F2);
  static const Color textPrimary = abyss;
  static const Color textSecondary = deepTeal;
  static const Color textHint = Color(0xFF7A9B97);
  static const Color border = paleMint;
  static const Color divider = Color(0xFFDFF3EE);

  // ── Glass ──────────────────────────────────────────────────────────
  static const Color glassWhite = Color(0xB3FFFFFF); // white 70%
  static const Color glassDark = Color(0x99024A4B); // deep teal 60%
  static const Color glassBorderLight = Color(0x339CFBDF);
  static const Color glassBorderDark = Color(0x59FFFFFF);

  // ── Event status ───────────────────────────────────────────────────
  static const Color statusDraft = Color(0xFF6B7280);
  static const Color statusPending = Color(0xFFB45309);
  static const Color statusApproved = emerald;
  static const Color statusRejected = error;
  static const Color statusCancelled = Color(0xFF374151);

  // ── Gradients (Batch 1) ────────────────────────────────────────────
  /// Primary button: 135deg Teal → Deep Teal.
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [teal, deepTeal],
  );

  /// Compatibility alias for existing branded surfaces.
  static const LinearGradient brandGradient = primaryGradient;

  /// Featured card: 150deg Deep Teal → Teal.
  static const LinearGradient featuredGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [deepTeal, teal],
  );

  /// Hero: 165deg Teal → Deep Teal → Abyss.
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [teal, deepTeal, abyss],
    stops: [0.0, 0.52, 1.0],
  );

  /// Splash / success: radial-ish deep teal (approximated linear).
  static const LinearGradient abyssGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [deepTeal, abyss],
  );

  /// App background: Mist with a soft mint glow (top).
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [mist, Color(0xFFE5FAF4), Color(0xFFD5F9ED)],
    stops: [0.0, 0.55, 1.0],
  );

  // ── Shadows (Batch 1) ──────────────────────────────────────────────
  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: abyss.withOpacity(0.10),
      blurRadius: 24,
      offset: const Offset(0, 12),
    ),
  ];

  static List<BoxShadow> get deepShadow => [
    BoxShadow(
      color: abyss.withOpacity(0.28),
      blurRadius: 40,
      offset: const Offset(0, 18),
    ),
  ];

  static List<BoxShadow> get buttonShadow => [
    BoxShadow(
      color: teal.withOpacity(0.45),
      blurRadius: 24,
      offset: const Offset(0, 10),
    ),
  ];

  static List<BoxShadow> get mintShadow => [
    BoxShadow(
      color: mint.withOpacity(0.55),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];

  static List<BoxShadow> get dockShadow => [
    BoxShadow(
      color: abyss.withOpacity(0.45),
      blurRadius: 32,
      offset: const Offset(0, 14),
    ),
  ];
}
