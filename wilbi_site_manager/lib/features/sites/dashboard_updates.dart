import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum SiteChange {
  sites,
  checklist,
  rounds,
  selection,
  unlock,
  media,
  profile,
  users,
}

/// One private channel per C4 dashboard lifetime. No application rows travel
/// over the channel. The SDK rejoins after socket errors and timeouts.
class DashboardUpdates {
  final _events = StreamController<Set<SiteChange>>.broadcast(sync: true);
  final _pending = <SiteChange>{};
  Timer? _batch, _retry;
  RealtimeChannel? _channel;
  SupabaseClient? _client;
  Stream<Set<SiteChange>> get events => _events.stream;

  void connect(SupabaseClient client, String id) {
    if (_events.isClosed ||
        _channel != null ||
        client.auth.currentUser?.id != id) {
      return;
    }
    final channel = client.channel(
      'wilbi:$id',
      opts: const RealtimeChannelConfig(private: true),
    );
    _client = client;
    _channel = channel;
    bool current() =>
        identical(channel, _channel) && client.auth.currentUser?.id == id;
    for (final change in SiteChange.values) {
      channel.onBroadcast(
        event: change.name,
        callback: (_) {
          if (current()) invalidate(change);
        },
      );
    }
    channel.subscribe((status, error) {
      if (!current()) return;
      if (status == RealtimeSubscribeStatus.subscribed) {
        _retry?.cancel();
        // Also close the gap between initial reads and the first join.
        for (final change in SiteChange.values) {
          invalidate(change);
        }
      } else if (status == RealtimeSubscribeStatus.closed) {
        _channel = null;
        _retry?.cancel();
        _retry = Timer(const Duration(seconds: 5), () => connect(client, id));
      } else if (status == RealtimeSubscribeStatus.channelError &&
          _retry?.isActive != true) {
        // The SDK handles socket failures. A rejected join can otherwise
        // remain stalled even after the socket is healthy again.
        _retry = Timer(const Duration(seconds: 20), () async {
          if (!current()) return;
          _channel = null;
          await client.removeChannel(channel);
          connect(client, id);
        });
      }
    });
  }

  void invalidate(SiteChange change) {
    if (_events.isClosed) return;
    _pending.add(change);
    _batch ??= Timer(const Duration(milliseconds: 300), () {
      _batch = null;
      final changes = Set<SiteChange>.of(_pending);
      _pending.clear();
      _events.add(changes);
    });
  }

  void dispose() {
    _batch?.cancel();
    _retry?.cancel();
    final channel = _channel;
    _channel = null;
    unawaited(_events.close());
    if (channel != null) unawaited(_client!.removeChannel(channel));
  }
}

/// Keep a trailing refresh while a read, save or local edit is in progress.
mixin RemoteRefresh<T extends StatefulWidget> on State<T> {
  StreamSubscription<Set<SiteChange>>? _subscription;
  bool _pending = false;
  bool _reading = false;
  bool get holdRefresh => false;
  Future<void> refreshRemote();

  void listenFor(DashboardUpdates updates, Set<SiteChange> changes) {
    _subscription = updates.events.listen((batch) {
      if (!batch.any(changes.contains)) return;
      _pending = true;
      resumeRefresh();
    });
  }

  void resumeRefresh() {
    if (!mounted || !_pending || _reading || holdRefresh) return;
    _pending = false;
    _reading = true;
    unawaited(
      refreshRemote().whenComplete(() {
        _reading = false;
        resumeRefresh();
      }),
    );
  }

  @override
  void dispose() {
    _pending = false;
    _subscription?.cancel();
    super.dispose();
  }
}
