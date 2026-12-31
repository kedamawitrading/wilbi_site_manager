import 'package:flutter/material.dart';
import 'package:wilbi_site_manager/models/site.dart';
import 'package:wilbi_site_manager/models/user_profile.dart';

import 'site_list_controls_dialog.dart';

class DashboardActionBadge extends StatelessWidget {
  const DashboardActionBadge({
    super.key,
    required this.profile,
    required this.sites,
    required this.pendingUnlocks,
    required this.selectionStatus,
    required this.hasActiveRound,
    required this.onReview,
    required this.onAssignments,
    required this.onSelect,
  });

  final UserProfile profile;
  final List<Site> sites;
  final int pendingUnlocks;
  final String? selectionStatus;
  final bool hasActiveRound;
  final VoidCallback onReview;
  final VoidCallback onAssignments;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    if (!profile.isActive || profile.mustChangePassword) {
      return const SizedBox.shrink();
    }
    switch (profile.role) {
      case 'admin':
        if (pendingUnlocks == 0) return const SizedBox.shrink();
        return IconButton(
          tooltip: 'Review pending selection unlock requests ($pendingUnlocks)',
          onPressed: onReview,
          icon: Badge.count(
            count: pendingUnlocks,
            child: const Icon(Icons.lock_open_rounded),
          ),
        );
      case 'site_manager':
        final count = sites
            .where(
              (site) =>
                  site.siteManagerId == profile.id &&
                  SiteListControls.outstandingAssignments.matchesStatus(
                    site.status,
                  ),
            )
            .length;
        if (count == 0) return const SizedBox.shrink();
        return IconButton(
          tooltip: 'Show assigned sites awaiting completion ($count)',
          onPressed: onAssignments,
          icon: Badge.count(
            count: count,
            child: const Icon(Icons.pending_actions_rounded),
          ),
        );
      case 'client':
        if (selectionStatus == 'draft' && hasActiveRound && sites.isNotEmpty) {
          return IconButton(
            tooltip: 'Complete installation round selection',
            onPressed: onSelect,
            icon: const Badge(
              child: Icon(Icons.playlist_add_check_circle_outlined),
            ),
          );
        }
    }
    return const SizedBox.shrink();
  }
}
