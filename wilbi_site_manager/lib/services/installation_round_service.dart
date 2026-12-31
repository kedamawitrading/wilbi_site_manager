import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wilbi_site_manager/models/installation_round.dart';

class InstallationRoundService {
  final SupabaseClient supabase = Supabase.instance.client;

  Future<List<InstallationRound>> getRounds() async {
    final rows = await supabase
        .from('installation_rounds')
        .select('id, name, sequence, target_sites, is_active')
        .order('sequence');

    return rows.map((row) => InstallationRound.fromMap(row)).toList();
  }

  Future<String> getSelectionStatus() async {
    final row = await supabase
        .from('installation_selection')
        .select('status')
        .eq('id', true)
        .single();
    return row['status'] as String;
  }

  Future<Map<String, String?>> getSelectionState() async {
    final row = await supabase
        .from('installation_selection')
        .select('status, confirmed_at')
        .eq('id', true)
        .single();
    return {
      'status': row['status'] as String,
      'confirmed_at': row['confirmed_at'] as String?,
    };
  }

  Future<Map<String, int>> getAssignedSiteCounts() async {
    final rows = await supabase
        .from('sites')
        .select('installation_round_id')
        .eq('is_deleted', false)
        .not('installation_round_id', 'is', null);

    final counts = <String, int>{};
    for (final row in rows) {
      final roundId = row['installation_round_id'] as String?;
      if (roundId != null) counts.update(roundId, (count) => count + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  Future<void> createRound({
    required String name,
    required int sequence,
    required int targetSites,
  }) async {
    await supabase.rpc(
      'create_installation_round',
      params: {
        'p_name': name,
        'p_sequence': sequence,
        'p_target_sites': targetSites,
      },
    );
  }

  Future<void> updateRound({
    required String id,
    required String name,
    required int targetSites,
  }) async {
    await supabase.rpc(
      'update_installation_round',
      params: {
        'p_round_id': id,
        'p_name': name,
        'p_target_sites': targetSites,
      },
    );
  }

  Future<void> deactivateRound(String id) async {
    await supabase.rpc(
      'deactivate_installation_round',
      params: {'p_round_id': id},
    );
  }

  Future<void> saveSelection(Map<String, String> assignments) async {
    final payload = assignments.entries
        .map(
          (entry) => {
            'site_id': entry.key,
            'installation_round_id': entry.value,
          },
        )
        .toList();
    await supabase.rpc(
      'save_installation_selection',
      params: {'p_assignments': payload},
    );
  }

  Future<void> confirmSelection() async {
    await supabase.rpc('confirm_installation_selection');
  }

  Future<void> requestUnlock(String reason) async {
    await supabase.rpc(
      'request_selection_unlock',
      params: {'p_reason': reason},
    );
  }

  Future<Map<String, dynamic>?> getLatestUnlockRequest() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return null;
    final row = await supabase
        .from('selection_unlock_requests')
        .select('status, review_reason, requested_at, reviewed_at')
        .eq('requested_by', userId)
        .order('requested_at', ascending: false)
        .limit(1)
        .maybeSingle();
    return row == null ? null : Map<String, dynamic>.from(row);
  }

  Future<int> countPendingUnlockRequests() async {
    return await supabase
        .from('selection_unlock_requests')
        .count(CountOption.exact)
        .eq('status', 'pending');
  }

  Future<List<Map<String, dynamic>>> getPendingUnlockRequests() async {
    final rows = await supabase
        .from('selection_unlock_requests')
        .select(
          'id, request_reason, requested_at, '
          'requester:profiles!selection_unlock_requests_requested_by_fkey(full_name)',
        )
        .eq('status', 'pending')
        .order('requested_at');
    return rows.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  Future<void> reviewUnlockRequest({
    required String requestId,
    required String decision,
    String? reason,
  }) async {
    await supabase.rpc(
      'review_selection_unlock_request',
      params: {
        'p_request_id': requestId,
        'p_decision': decision,
        'p_review_reason': reason,
      },
    );
  }
}
