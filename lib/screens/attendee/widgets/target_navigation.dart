import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../providers/data_providers.dart';
import '../../../routing/app_routes.dart';

void targetBack(BuildContext context, String fallback) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(fallback);
  }
}

void targetMainNavigation(BuildContext context, WidgetRef ref, int index) {
  ref.read(bottomNavIndexProvider.notifier).state = index;
  if (index == 0) {
    ref.invalidate(approvedEventsProvider);
    ref.invalidate(myEventsProvider);
    ref.invalidate(myAssignmentsProvider);
    ref.invalidate(pendingReviewProvider);
  }
  context.go(AppRoutes.home);
}
