/// Spacing, radius and sizing tokens. All screens use these values so
/// layout stays consistent across roles and screen sizes (NFR-USA-06).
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
  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 24;
  static const double radiusFull = 999;

  // Component sizes
  static const double buttonHeight = 52;
  static const double fieldHeight = 56;
  static const double bottomNavHeight = 72;
  static const double appBarHeight = 64;
  static const double touchTarget = 48;

  // Card elevation
  static const double cardElevation = 2;

  // Breakpoints for responsive layouts
  static const double breakpointTablet = 720;
  static const double breakpointDesktop = 1100;
}
