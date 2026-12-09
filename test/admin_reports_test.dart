import 'dart:async';

import 'package:eventpulse/core/theme/app_theme.dart';
import 'package:eventpulse/models/enums.dart';
import 'package:eventpulse/models/event_report.dart';
import 'package:eventpulse/models/user_profile.dart';
import 'package:eventpulse/providers/auth_provider.dart';
import 'package:eventpulse/providers/data_providers.dart';
import 'package:eventpulse/repositories/auth_repository.dart';
import 'package:eventpulse/repositories/report_repository.dart';
import 'package:eventpulse/screens/admin/admin_reports_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _admin = UserProfile(id: 'admin', email: 'admin@example.test', fullName: 'Admin',
    phone: '', role: UserRole.admin, status: AccountStatus.active);
const _open = EventReport(id: 'open', eventId: 'event', reportedBy: 'user',
    reason: 'Incorrect venue', status: ReportStatus.open, eventTitle: 'Open event');
const _closed = EventReport(id: 'closed', eventId: 'event-2', reportedBy: 'user',
    reason: 'Already reviewed', status: ReportStatus.dismissed, eventTitle: 'Closed event');

class _Auth extends AuthNotifier {
  _Auth() : super(AuthRepository()) { state = const AuthState(profile: _admin); }
}

class _Reports extends ReportRepository {
  final pending = Completer<void>();
  int calls = 0;
  String? status;
  @override
  Future<void> setStatus(String reportId, String status) {
    calls++;
    this.status = status;
    return pending.future;
  }
}

Widget _app(_Reports repo) => ProviderScope(
  overrides: [
    authProvider.overrideWith((ref) => _Auth()),
    reportRepositoryProvider.overrideWithValue(repo),
    openReportsProvider.overrideWith((ref) async => [_open]),
    closedReportsProvider.overrideWith((ref) async => [_closed]),
  ],
  child: MaterialApp(theme: AppTheme.light, home: const AdminReportsScreen()),
);

void main() {
  testWidgets('administrator can switch between open and closed reports', (tester) async {
    await tester.pumpWidget(_app(_Reports()));
    await tester.pumpAndSettle();
    expect(find.text('Open event'), findsOneWidget);
    expect(find.text('Closed event'), findsNothing);
    await tester.tap(find.text('Closed'));
    await tester.pumpAndSettle();
    expect(find.text('Closed event'), findsOneWidget);
    expect(find.text('Dismissed'), findsOneWidget);
    expect(find.text('Mark resolved'), findsNothing);
    await tester.tap(find.text('Open · 1'));
    await tester.pumpAndSettle();
    expect(find.text('Open event'), findsOneWidget);
    expect(find.text('Mark resolved'), findsOneWidget);
  });

  testWidgets('a pending moderation decision blocks conflicting actions and survives disposal', (tester) async {
    final repo = _Reports();
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark resolved'));
    await tester.tap(find.text('Dismiss'));
    expect(repo.calls, 1);
    expect(repo.status, 'resolved');
    await tester.pumpWidget(const SizedBox());
    repo.pending.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
