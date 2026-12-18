/* This module provides the site data asynchronously */

import '../models/site.dart';

class SiteService {
  bool failNextRequest = false;

  final List<Site> _sites = [
    Site(id: 'site-001', name: 'Bole', latitude: 8.98, longitude: 38.79),
    Site(
      id: 'site-002',
      name: 'Megenagna',
      latitude: 9.02,
      longitude: 38.81,
      installationRound: 1,
      status: 'in_progress',
    ),
    Site(
      id: 'site-003',
      name: 'Mexico',
      latitude: 9.00,
      longitude: 38.74,
      installationRound: 1,
      status: 'completed',
    ),
    Site(
      id: 'site-004',
      name: 'CMC',
      latitude: 9.04,
      longitude: 38.85,
      installationRound: 1,
      status: 'pending',
    ),
  ];

  Future<List<Site>> getSites() async {
    await Future.delayed(const Duration(seconds: 5));

    if (failNextRequest) {
      failNextRequest = false;
      throw Exception('Simulated Network Failure');
    }

    return List<Site>.of(_sites);
  }

  Future<Site> addSite({
    required String name,
    required double latitude,
    required double longitude,
    String status = 'pending',
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));

    final newSite = Site(
      id: 'site-${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      latitude: latitude,
      longitude: longitude,
      status: status,
    );

    _sites.add(newSite);

    return newSite;
  }

  Future<Site> updateSite(Site updatedSite) async {
    await Future.delayed(const Duration(milliseconds: 300));

    final index = _sites.indexWhere((site) => site.id == updatedSite.id);

    if (index == -1) {
      throw Exception('Site Not Found');
    }

    _sites[index] = updatedSite;

    return updatedSite;
  }
}
