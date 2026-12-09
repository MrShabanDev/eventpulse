import 'package:flutter/material.dart';

import '../ep/ep_field.dart';

/// Compatibility adapter for the shared EP labelled form field.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.validator,
    this.keyboardType,
    this.isPassword = false,
    this.isMultiline = false,
    this.maxLines = 1,
    this.prefixIcon,
    this.suffixIcon,
    this.onSubmitted,
    this.enabled = true,
    this.autofillHints,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final bool isPassword;
  final bool isMultiline;
  final int maxLines;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) => EPTextField(
    controller: controller,
    label: label,
    hint: hint,
    validator: validator,
    keyboardType: keyboardType,
    isPassword: isPassword,
    isMultiline: isMultiline,
    maxLines: maxLines,
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    onSubmitted: onSubmitted,
    enabled: enabled,
    autofillHints: autofillHints,
  );
}
