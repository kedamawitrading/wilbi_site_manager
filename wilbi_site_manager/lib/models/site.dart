class Site {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final String status;
  final String? cityName;
  final String? directions;
  final int? wildberriesInternalId;
  final int? wildberriesExternalId;
  final String? siteManagerId;
  final String? siteManagerName;
  final String? installationRoundId;
  final String? installationRoundName;
  final int? installationRoundSequence;
  final String? createdByName;
  final String? updatedByName;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Site({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.status = 'pending',
    this.cityName,
    this.directions,
    this.wildberriesInternalId,
    this.wildberriesExternalId,
    this.siteManagerId,
    this.siteManagerName,
    this.installationRoundId,
    this.installationRoundName,
    this.installationRoundSequence,
    this.createdByName,
    this.updatedByName,
    this.createdAt,
    this.updatedAt,
  });

  factory Site.fromMap(Map<String, dynamic> map) {
    final roundValue = map['round'];
    final round = roundValue is Map
        ? Map<String, dynamic>.from(roundValue)
        : null;
    final managerValue = map['manager'];
    final manager = managerValue is Map
        ? Map<String, dynamic>.from(managerValue)
        : null;
    final createdByValue = map['created_by_profile'];
    final createdBy = createdByValue is Map
        ? Map<String, dynamic>.from(createdByValue)
        : null;
    final updatedByValue = map['updated_by_profile'];
    final updatedBy = updatedByValue is Map
        ? Map<String, dynamic>.from(updatedByValue)
        : null;

    return Site(
      id: map['id'] as String,
      name: map['name'] as String,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      status: map['status'] as String? ?? 'pending',
      cityName: map['city_name'] as String?,
      directions: map['directions'] as String?,
      wildberriesInternalId: (map['wildberries_internal_id'] as num?)?.toInt(),
      wildberriesExternalId: (map['wildberries_external_id'] as num?)?.toInt(),
      siteManagerId: map['site_manager_id'] as String?,
      siteManagerName: manager?['full_name'] as String?,
      installationRoundId: map['installation_round_id'] as String?,
      installationRoundName: round?['name'] as String?,
      installationRoundSequence: (round?['sequence'] as num?)?.toInt(),
      createdByName: createdBy?['full_name'] as String?,
      updatedByName: updatedBy?['full_name'] as String?,
      createdAt: _dateTimeFrom(map['created_at']),
      updatedAt: _dateTimeFrom(map['updated_at']),
    );
  }

  String get installationRoundLabel {
    if (installationRoundId == null) return 'Not selected for installation';
    if (installationRoundName?.isNotEmpty == true) return installationRoundName!;
    return installationRoundSequence == null
        ? 'Assigned to an installation round'
        : 'Round $installationRoundSequence';
  }

  Site copyWith({String? status}) => Site(
    id: id,
    name: name,
    latitude: latitude,
    longitude: longitude,
    status: status ?? this.status,
    cityName: cityName,
    directions: directions,
    wildberriesInternalId: wildberriesInternalId,
    wildberriesExternalId: wildberriesExternalId,
    siteManagerId: siteManagerId,
    siteManagerName: siteManagerName,
    installationRoundId: installationRoundId,
    installationRoundName: installationRoundName,
    installationRoundSequence: installationRoundSequence,
    createdByName: createdByName,
    updatedByName: updatedByName,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  static DateTime? _dateTimeFrom(Object? value) => value is String
      ? DateTime.tryParse(value)
      : value is DateTime
      ? value
      : null;
}
