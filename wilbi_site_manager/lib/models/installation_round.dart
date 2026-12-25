class InstallationRound {
  final String id;
  final String name;
  final int sequence;
  final int targetSites;
  final bool isActive;

  const InstallationRound({
    required this.id,
    required this.name,
    required this.sequence,
    required this.targetSites,
    required this.isActive,
  });

  factory InstallationRound.fromMap(Map<String, dynamic> map) {
    return InstallationRound(
      id: map['id'] as String,
      name: map['name'] as String,
      sequence: (map['sequence'] as num).toInt(),
      targetSites: (map['target_sites'] as num).toInt(),
      isActive: map['is_active'] as bool,
    );
  }
}
