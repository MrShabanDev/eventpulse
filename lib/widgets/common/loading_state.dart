import 'package:flutter/material.dart';

import '../ep/ep_states.dart';

class LoadingState extends StatelessWidget {
  const LoadingState({super.key, this.message});
  final String? message;

  @override
  Widget build(BuildContext context) => EPSpinner(message: message);
}

class LoadingOverlay extends StatelessWidget {
  const LoadingOverlay({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      child,
      const Positioned.fill(
        child: ColoredBox(color: Color(0x66012F34), child: EPSpinner()),
      ),
    ],
  );
}
