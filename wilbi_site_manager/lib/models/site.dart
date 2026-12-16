/* This module defines the Site data model */

class Site {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final String status;
  final int? installationRound;

  Site({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.status = 'non_selected',
    this.installationRound,
  });
}
