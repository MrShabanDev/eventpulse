import 'package:flutter/material.dart';

import '../ep/ep_states.dart';

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) =>
      EPErrorState(message: message, onRetry: onRetry);
}
