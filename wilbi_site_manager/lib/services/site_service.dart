import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/site.dart';

class SiteService {
  final SupabaseClient supabase = Supabase.instance.client;

  static const _siteColumns =
      'id, name, latitude, longitude, status, site_manager_id, '
      'installation_round_id, '
      'round:installation_rounds!sites_installation_round_id_fkey('
      'name, sequence), '
      'manager:profiles!sites_site_manager_id_fkey(full_name)';

  static const _adminSiteColumns =
      '*, round:installation_rounds!sites_installation_round_id_fkey('
      'name, sequence), '
      'manager:profiles!sites_site_manager_id_fkey(full_name), '
      'created_by_profile:profiles!sites_created_by_fkey(full_name), '
      'updated_by_profile:profiles!sites_updated_by_fkey(full_name)';

  Future<List<Site>> getSites({bool includeAdminMetadata = false}) async {
    final rows = await supabase
        .from('sites')
        .select(includeAdminMetadata ? _adminSiteColumns : _siteColumns)
        .eq('is_deleted', false)
        .order('name');

    return rows.map((row) => Site.fromMap(row)).toList();
  }

  Future<Site> addSite({
    required String name,
    required double latitude,
    required double longitude,
  }) async {
    final created = await supabase.rpc(
      'create_site',
      params: {
        'p_name': name,
        'p_latitude': latitude,
        'p_longitude': longitude,
      },
    );

    final row = Map<String, dynamic>.from(created as Map);
    return _getSite(row['id'] as String, includeAdminMetadata: true);
  }

  Future<Site> updateSite(Site updatedSite) async {
    await supabase.rpc(
      'update_site',
      params: {
        'p_site_id': updatedSite.id,
        'p_name': updatedSite.name,
        'p_latitude': updatedSite.latitude,
        'p_longitude': updatedSite.longitude,
      },
    );

    return _getSite(updatedSite.id, includeAdminMetadata: true);
  }

  Future<void> deleteSite(String siteId) async {
    await supabase.rpc('soft_delete_site', params: {'p_site_id': siteId});
  }

  Future<Site> getSiteById(String siteId, {bool includeAdminMetadata = false}) {
    return _getSite(siteId, includeAdminMetadata: includeAdminMetadata);
  }

  Future<Site> _getSite(
    String siteId, {
    required bool includeAdminMetadata,
  }) async {
    final row = await supabase
        .from('sites')
        .select(includeAdminMetadata ? _adminSiteColumns : _siteColumns)
        .eq('id', siteId)
        .single();

    return Site.fromMap(row);
  }
}
