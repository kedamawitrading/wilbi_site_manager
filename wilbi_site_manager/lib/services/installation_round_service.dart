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
}
