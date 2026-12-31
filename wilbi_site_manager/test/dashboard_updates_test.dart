import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wilbi_site_manager/features/sites/dashboard_updates.dart';
import 'package:wilbi_site_manager/features/sites/widgets/site_checklist_panel.dart';
import 'package:wilbi_site_manager/features/sites/widgets/installation_selection_dialog.dart';
import 'package:wilbi_site_manager/models/site_checklist.dart';
import 'package:wilbi_site_manager/models/site.dart';
import 'package:wilbi_site_manager/models/installation_round.dart';
import 'package:wilbi_site_manager/services/site_service.dart';
import 'package:wilbi_site_manager/services/installation_round_service.dart';

class _Sites extends Fake implements SiteService {
  int reads = 0;
  Completer<SiteChecklist>? delay;
  @override
  Future<SiteChecklist> getChecklist(String siteId) async {
    reads++;
    if (delay != null) return delay!.future;
    return SiteChecklist.fromMap({});
  }

  @override
  Future<List<Site>> getSites({bool includeAdminMetadata = false}) async {
    reads++;
    return [const Site(id: '1', name: 'First', latitude: 0, longitude: 0)];
  }
}

class _Rounds extends Fake implements InstallationRoundService {
  @override
  Future<List<InstallationRound>> getRounds() async => [
    const InstallationRound(
      id: 'r',
      name: 'North',
      sequence: 1,
      targetSites: 2,
      isActive: true,
    ),
  ];
  @override
  Future<Map<String, String?>> getSelectionState() async => {'status': 'draft'};
  @override
  Future<Map<String, dynamic>?> getLatestUnlockRequest() async => null;
}

class _Auth extends Fake implements GoTrueClient {
  @override
  User? currentUser = const User(
    id: 'me',
    appMetadata: {},
    userMetadata: {},
    aud: 'authenticated',
    createdAt: '',
  );
}

class _Channel extends Fake implements RealtimeChannel {
  final callbacks = <String, void Function(Map<String, dynamic>)>{};
  late void Function(RealtimeSubscribeStatus, Object?) notify;
  @override
  RealtimeChannel onBroadcast({
    required String event,
    required void Function(Map<String, dynamic>) callback,
  }) {
    callbacks[event] = callback;
    return this;
  }

  @override
  RealtimeChannel subscribe([
    void Function(RealtimeSubscribeStatus, Object?)? callback,
    Duration? timeout,
  ]) {
    notify = callback!;
    return this;
  }
}

class _Client extends Fake implements SupabaseClient {
  @override
  final _Auth auth = _Auth();
  final channels = <_Channel>[];
  int removed = 0;
  @override
  RealtimeChannel channel(
    String name, {
    RealtimeChannelConfig opts = const RealtimeChannelConfig(),
  }) {
    expectSync(name, 'wilbi:me');
    expectSync(opts.private, isTrue);
    channels.add(_Channel());
    return channels.last;
  }

  @override
  Future<String> removeChannel(RealtimeChannel channel) async {
    removed++;
    return 'ok';
  }
}

void main() {
  const tick = Duration(milliseconds: 350);
  late DashboardUpdates updates;
  late _Sites sites;
  setUp(() {
    updates = DashboardUpdates();
    sites = _Sites();
  });
  tearDown(() => updates.dispose());

  testWidgets(
    'one private join, coalescing, reconnect catchup and identity fence',
    (tester) async {
      final client = _Client();
      final batches = <Set<SiteChange>>[];
      updates.events.listen(batches.add);
      updates.connect(client, 'other');
      expect(client.channels, isEmpty);
      updates.connect(client, 'me');
      updates.connect(client, 'me');
      final channel = client.channels.single;
      channel.notify(RealtimeSubscribeStatus.subscribed, null);
      await tester.pump(tick);
      expect(batches.single, SiteChange.values.toSet());
      for (final name in ['media', 'media', 'profile', 'unlock']) {
        channel.callbacks[name]!({'status': 'ignored'});
      }
      await tester.pump(tick);
      expect(batches.last, {
        SiteChange.media,
        SiteChange.profile,
        SiteChange.unlock,
      });
      channel.notify(RealtimeSubscribeStatus.channelError, null);
      channel.notify(RealtimeSubscribeStatus.subscribed, null);
      await tester.pump(tick);
      expect(batches.last, SiteChange.values.toSet());
      client.auth.currentUser = null;
      channel.callbacks['sites']!({});
      await tester.pump(tick);
      expect(batches, hasLength(3));
      updates.dispose();
      expect(client.removed, 1);
    },
  );

  testWidgets(
    'closed channel reconnects once and disposed sessions never rejoin',
    (tester) async {
      final client = _Client();
      updates.connect(client, 'me');
      final original = client.channels.single;
      original.notify(RealtimeSubscribeStatus.closed, null);
      await tester.pump(const Duration(seconds: 5));
      expect(client.channels, hasLength(2));
      final batches = <Set<SiteChange>>[];
      updates.events.listen(batches.add);
      original.callbacks['media']!({});
      await tester.pump(tick);
      expect(batches, isEmpty);
      client.channels.last.notify(RealtimeSubscribeStatus.channelError, null);
      updates.dispose();
      await tester.pump(const Duration(seconds: 25));
      expect(client.channels, hasLength(2));
      expect(client.removed, 1);
    },
  );

  Future<void> checklist(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SiteChecklistPanel(
              updates: updates,
              siteService: sites,
              siteId: '1',
              canEdit: true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('dirty checklist holds reload until edits are reverted', (
    tester,
  ) async {
    await checklist(tester);
    final item = find.text('Old wayfinding sign dismantled');
    await tester.tap(item);
    await tester.pump();
    updates.invalidate(SiteChange.checklist);
    await tester.pump(tick);
    expect(sites.reads, 1);
    expect(find.text('Unsaved changes'), findsOneWidget);
    await tester.tap(item);
    await tester.pumpAndSettle();
    expect(sites.reads, 2);
  });

  testWidgets(
    'batch during read schedules one trailing read and disposal stops reads',
    (tester) async {
      await checklist(tester);
      sites.delay = Completer();
      updates.invalidate(SiteChange.checklist);
      await tester.pump(tick);
      updates.invalidate(SiteChange.checklist);
      updates.invalidate(SiteChange.checklist);
      await tester.pump(tick);
      expect(sites.reads, 2);
      sites.delay!.complete(SiteChecklist.fromMap({}));
      sites.delay = null;
      await tester.pumpAndSettle();
      expect(sites.reads, 3);
      await tester.pumpWidget(const SizedBox());
      updates.invalidate(SiteChange.checklist);
      await tester.pump(tick);
      expect(sites.reads, 3);
    },
  );

  testWidgets('remote selection refresh respects unsaved assignments', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InstallationSelectionDialog(
            updates: updates,
            siteService: sites,
            roundService: _Rounds(),
            onConfirmed: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    updates.invalidate(SiteChange.unlock);
    await tester.pump(tick);
    await tester.pumpAndSettle();
    expect(sites.reads, 2);
    await tester.tap(find.byType(DropdownButtonFormField<String?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('North').last);
    await tester.pumpAndSettle();
    updates.invalidate(SiteChange.selection);
    await tester.pump(tick);
    expect(sites.reads, 2);
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Save Draft'),
          )
          .onPressed,
      isNotNull,
    );
  });
}
