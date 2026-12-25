class SiteChecklist {
  static const totalItems = 6;

  final bool oldWayfindingSignDismantled;
  final bool oldLightboxSignDismantled;
  final bool newWayfindingSignMounted;
  final bool newLightboxSignMounted;
  final bool electricalConnectionTested;
  final bool mountingFittingTested;

  const SiteChecklist({
    required this.oldWayfindingSignDismantled,
    required this.oldLightboxSignDismantled,
    required this.newWayfindingSignMounted,
    required this.newLightboxSignMounted,
    required this.electricalConnectionTested,
    required this.mountingFittingTested,
  });

  int get completedItems => [
        oldWayfindingSignDismantled,
        oldLightboxSignDismantled,
        newWayfindingSignMounted,
        newLightboxSignMounted,
        electricalConnectionTested,
        mountingFittingTested,
      ].where((isComplete) => isComplete).length;

  double get progress => completedItems / totalItems;

  factory SiteChecklist.fromMap(Map<String, dynamic> map) {
    return SiteChecklist(
      oldWayfindingSignDismantled:
          map['old_wayfinding_sign_dismantled'] as bool? ?? false,
      oldLightboxSignDismantled:
          map['old_lightbox_sign_dismantled'] as bool? ?? false,
      newWayfindingSignMounted:
          map['new_wayfinding_sign_mounted'] as bool? ?? false,
      newLightboxSignMounted:
          map['new_lightbox_sign_mounted'] as bool? ?? false,
      electricalConnectionTested:
          map['electrical_connection_tested'] as bool? ?? false,
      mountingFittingTested: map['mounting_fitting_tested'] as bool? ?? false,
    );
  }

  SiteChecklist copyWith({
    bool? oldWayfindingSignDismantled,
    bool? oldLightboxSignDismantled,
    bool? newWayfindingSignMounted,
    bool? newLightboxSignMounted,
    bool? electricalConnectionTested,
    bool? mountingFittingTested,
  }) {
    return SiteChecklist(
      oldWayfindingSignDismantled:
          oldWayfindingSignDismantled ?? this.oldWayfindingSignDismantled,
      oldLightboxSignDismantled:
          oldLightboxSignDismantled ?? this.oldLightboxSignDismantled,
      newWayfindingSignMounted:
          newWayfindingSignMounted ?? this.newWayfindingSignMounted,
      newLightboxSignMounted:
          newLightboxSignMounted ?? this.newLightboxSignMounted,
      electricalConnectionTested:
          electricalConnectionTested ?? this.electricalConnectionTested,
      mountingFittingTested: mountingFittingTested ?? this.mountingFittingTested,
    );
  }

  bool hasSameValuesAs(SiteChecklist other) =>
      oldWayfindingSignDismantled == other.oldWayfindingSignDismantled &&
      oldLightboxSignDismantled == other.oldLightboxSignDismantled &&
      newWayfindingSignMounted == other.newWayfindingSignMounted &&
      newLightboxSignMounted == other.newLightboxSignMounted &&
      electricalConnectionTested == other.electricalConnectionTested &&
      mountingFittingTested == other.mountingFittingTested;
}
