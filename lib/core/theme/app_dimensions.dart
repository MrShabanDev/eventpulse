/// Spacing, radius and sizing tokens — Batch 1 master values.
///
/// Buttons 56px / radius 18 · Fields 52px / radius 18 · Chips 48px ·
/// Pills 28px · Dock 74px / radius 30 · Cards radius 22–26 · 4pt grid.
class AppDimensions {
  AppDimensions._();

  // Spacing scale (4pt grid)
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  // Border radius
  static const double radiusSm = 12;
  static const double radiusMd = 14;
  static const double radiusLg = 18;
  static const double radiusXl = 22;
  static const double radiusXxl = 26;
  static const double radiusFull = 999;

  // Component sizes (Batch 1)
  static const double buttonHeight = 56;
  static const double buttonSmallHeight = 44;
  static const double fieldHeight = 52;
  static const double chipHeight = 48;
  static const double pillHeight = 28;
  static const double bottomNavHeight = 74;
  static const double touchTarget = 48;

  // Card elevation
  static const double cardElevation = 0;

  // Breakpoints for responsive layouts
  static const double breakpointTablet = 720;
  static const double breakpointDesktop = 1100;
}
