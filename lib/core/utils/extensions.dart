import 'package:flutter/material.dart';

import '../../widgets/ep/ep_feedback.dart';

extension ContextX on BuildContext {
  ThemeData get theme => Theme.of(this);
  TextTheme get textTheme => Theme.of(this).textTheme;
  ColorScheme get colors => Theme.of(this).colorScheme;
  MediaQueryData get media => MediaQuery.of(this);
  bool get isTablet => MediaQuery.of(this).size.width >= 720;
  bool get isDesktop => MediaQuery.of(this).size.width >= 1100;

  void showSuccess(String message) => EPToast.success(this, message);

  void showError(String message) => EPToast.error(this, message);

  void showInfo(String message) =>
      EPToast.show(this, message, icon: Icons.info_outline_rounded);
}
