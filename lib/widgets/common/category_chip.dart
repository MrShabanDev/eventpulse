import 'package:flutter/material.dart';

import '../ep/ep_chip.dart';

class CategoryChip extends StatelessWidget {
  const CategoryChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) =>
      EPChip(label: label, selected: selected, onTap: onTap);
}
