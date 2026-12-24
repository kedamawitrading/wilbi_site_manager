import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/site.dart';
import '../models/site_checklist.dart';

class SiteService {
  final SupabaseClient supabase = Supabase.instance.client;

  static const _siteColumns =
      'id, name, latitude, longitude, status, city_name, directions, site_manager_id, '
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

  Future<void> assignSiteManager(String siteId, String? managerId) async {
    await supabase.rpc(
      'assign_site_manager',
      params: {'p_site_id': siteId, 'p_manager_id': managerId},
    );
  }

  Future<SiteChecklist> getChecklist(String siteId) async {
    final row = await supabase
        .from('site_installation_checklists')
        .select(
          'old_wayfinding_sign_dismantled, old_lightbox_sign_dismantled, '
          'new_wayfinding_sign_mounted, new_lightbox_sign_mounted, '
          'electrical_connection_tested, mounting_fitting_tested',
        )
        .eq('site_id', siteId)
        .single();

    return SiteChecklist.fromMap(row);
  }

  Future<String> updateChecklist(String siteId, SiteChecklist checklist) async {
    final result = await supabase.rpc(
      'update_site_checklist',
      params: {
        'p_site_id': siteId,
        'p_old_wayfinding_sign_dismantled':
            checklist.oldWayfindingSignDismantled,
        'p_old_lightbox_sign_dismantled': checklist.oldLightboxSignDismantled,
        'p_new_wayfinding_sign_mounted': checklist.newWayfindingSignMounted,
        'p_new_lightbox_sign_mounted': checklist.newLightboxSignMounted,
        'p_electrical_connection_tested': checklist.electricalConnectionTested,
        'p_mounting_fitting_tested': checklist.mountingFittingTested,
      },
    );

    final response = Map<String, dynamic>.from(result as Map);
    return response['status'] as String;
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
