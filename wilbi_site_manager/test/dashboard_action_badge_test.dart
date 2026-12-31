import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wilbi_site_manager/features/sites/widgets/dashboard_action_badge.dart';
import 'package:wilbi_site_manager/features/sites/widgets/site_list_controls_dialog.dart';
import 'package:wilbi_site_manager/models/site.dart';
import 'package:wilbi_site_manager/models/user_profile.dart';

void main() {
  Site site(String id, String status, [String? manager = 'me']) => Site(
    id: id,
    name: id,
    latitude: 0,
    longitude: 0,
    status: status,
    siteManagerId: manager,
  );
  final sites = [
    site('a', 'pending'),
    site('b', 'in_progress'),
    site('c', 'completed'),
    site('d', 'pending', 'other'),
    site('e', 'pending', null),
  ];
  String? opened;
  Widget dashboard(
    String role, {
    int pending = 1,
    String? status = 'draft',
    bool active = true,
    bool rounds = true,
    List<Site>? data,
  }) => MaterialApp(
    home: Scaffold(
      appBar: AppBar(
        actions: [
          DashboardActionBadge(
            profile: UserProfile(
              id: 'me',
              fullName: 'Test',
              role: role,
              isActive: active,
              mustChangePassword: false,
            ),
            sites: data ?? sites,
            pendingUnlocks: pending,
            selectionStatus: status,
            hasActiveRound: rounds,
            onReview: () => opened = 'review',
            onAssignments: () => opened = 'assigned',
            onSelect: () => opened = 'selection',
          ),
        ],
      ),
    ),
  );

  testWidgets('review opens without clearing pending requests', (tester) async {
    await tester.pumpWidget(dashboard('admin'));
    expect(find.text('1'), findsOneWidget);
    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();
    expect(opened, 'review');
    expect(find.text('1'), findsOneWidget);
    await tester.pumpWidget(dashboard('admin', pending: 0));
    expect(find.byType(Badge), findsNothing);
  });

  testWidgets(
    'manager counts only own unfinished sites and follows saves and removal',
    (tester) async {
      await tester.pumpWidget(dashboard('site_manager'));
      expect(find.text('2'), findsOneWidget);
      await tester.tap(find.byType(IconButton));
      expect(opened, 'assigned');
      await tester.pumpWidget(
        dashboard(
          'site_manager',
          data: [
            sites.first.copyWith(status: 'completed'),
            ...sites.skip(1),
          ],
        ),
      );
      expect(find.text('1'), findsOneWidget);
      await tester.pumpWidget(
        dashboard('site_manager', data: sites.skip(2).toList()),
      );
      expect(find.byType(Badge), findsNothing);
    },
  );

  testWidgets('client draft, confirmation, pending review and reopening', (
    tester,
  ) async {
    await tester.pumpWidget(dashboard('client'));
    await tester.tap(find.byType(IconButton));
    expect(opened, 'selection');
    expect(find.byType(Badge), findsOneWidget);
    await tester.pumpWidget(dashboard('client', status: 'confirmed'));
    expect(find.byType(Badge), findsNothing);
    await tester.pumpWidget(dashboard('client'));
    expect(find.byType(Badge), findsOneWidget);
    for (final page in [
      dashboard('client', status: null),
      dashboard('client', rounds: false),
      dashboard('client', data: []),
    ]) {
      await tester.pumpWidget(page);
      expect(find.byType(Badge), findsNothing);
    }
  });

  testWidgets('restricted counts do not survive profile changes', (
    tester,
  ) async {
    await tester.pumpWidget(dashboard('admin'));
    expect(find.byType(Badge), findsOneWidget);
    for (final page in [
      dashboard('client', status: 'confirmed'),
      dashboard('admin', active: false),
      dashboard('unknown'),
    ]) {
      await tester.pumpWidget(page);
      expect(find.byType(Badge), findsNothing);
    }
  });

  test('assignment filter remains valid in the manager controls', () {
    const filter = SiteListControls.outstandingAssignments;
    final normalized = filter.normalizedFor(
      sites: sites,
      rounds: const [],
      profile: const UserProfile(
        id: 'me',
        fullName: 'Test',
        role: 'site_manager',
        isActive: true,
        mustChangePassword: false,
      ),
    );
    expect(normalized.hasSameValuesAs(filter), isTrue);
    expect(normalized.assignment, '__assigned__');
    expect(normalized.matchesStatus('completed'), isFalse);
    expect(normalized.matchesStatus('pending'), isTrue);
    expect(normalized.matchesStatus('in_progress'), isTrue);
  });
}
