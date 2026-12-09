import 'package:flutter/material.dart';

import '../ep/ep_field.dart';

class AppSearchBar extends StatelessWidget {
  const AppSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
    this.hint = 'Search events, venues',
  });
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String hint;

  @override
  Widget build(BuildContext context) =>
      EPSearchField(controller: controller, onChanged: onChanged, hint: hint);
}
