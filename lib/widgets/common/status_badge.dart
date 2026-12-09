import 'package:flutter/material.dart';

import '../../models/enums.dart';
import '../ep/ep_chip.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});
  final EventStatus status;

  @override
  Widget build(BuildContext context) => EPStatusBadge(status: status);
}
