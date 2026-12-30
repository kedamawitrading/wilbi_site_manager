import 'package:wilbi_site_manager/features/auth/session_validation.dart';
/* This module manages dashboard state and displays the UI */

import 'dart:async';
import 'package:wilbi_site_manager/features/sites/dashboard_updates.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wilbi_site_manager/features/sites/widgets/site_details_view.dart';
import 'package:wilbi_site_manager/features/sites/widgets/dashboard_action_badge.dart';
import 'package:wilbi_site_manager/features/sites/widgets/site_form.dart';
import 'package:wilbi_site_manager/features/sites/widgets/site_list_tile.dart';
import 'package:wilbi_site_manager/features/sites/widgets/site_list_controls_dialog.dart';
import 'package:wilbi_site_manager/features/sites/widgets/installation_rounds_dialog.dart';
import 'package:wilbi_site_manager/features/sites/widgets/installation_selection_dialog.dart';
import 'package:wilbi_site_manager/features/sites/widgets/selection_unlock_requests_dialog.dart';
import 'package:wilbi_site_manager/models/site.dart';
import 'package:wilbi_site_manager/models/installation_round.dart';
import 'package:wilbi_site_manager/models/user_profile.dart';
import 'package:wilbi_site_manager/services/site_service.dart';
import 'package:wilbi_site_manager/services/installation_round_service.dart';
import 'package:wilbi_site_manager/services/user_service.dart';
import 'package:wilbi_site_manager/ui/widgets/app_feedback.dart';
import 'package:wilbi_site_manager/ui/widgets/app_alert.dart';
import 'package:wilbi_site_manager/ui/widgets/site_summary_card_widget.dart';
import 'package:wilbi_site_manager/ui/widgets/site_status_badge.dart';
import 'package:wilbi_site_manager/features/users/widgets/user_form.dart';
import 'package:wilbi_site_manager/features/users/widgets/user_management_dialog.dart';
import 'package:wilbi_site_manager/models/new_user.dart';

enum _DashboardMenuAction {
  adminSettings,
  installationSelection,
  appearance,
  resetPassword,
  refresh,
  logout,
}

class SitesDashboard extends StatefulWidget {
  final UserProfile profile;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  const SitesDashboard({
    super.key,
    required this.profile,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  @override
  State<SitesDashboard> createState() => _SitesDashboardState();
}

class _SitesDashboardState extends State<SitesDashboard> {
  final SiteService siteService = SiteService();
  final UserService userService = UserService();
  bool get canEditSites => widget.profile.isAdmin;

  String get firstName =>
      widget.profile.fullName.trim().split(RegExp(r'\s+')).first;

  void handleDashboardMenuAction(_DashboardMenuAction action) {
    switch (action) {
      case _DashboardMenuAction.adminSettings:
        showAdminSettings();
      case _DashboardMenuAction.installationSelection:
        openInstallationSelection();
      case _DashboardMenuAction.appearance:
        openAppearanceDialog();
      case _DashboardMenuAction.resetPassword:
        sendOwnPasswordReset();
      case _DashboardMenuAction.refresh:
        loadSites();
      case _DashboardMenuAction.logout:
        logout();
    }
  }

  Widget buildProfileMenu({required bool compact}) {
    final actions = <PopupMenuEntry<_DashboardMenuAction>>[];
    if (compact) {
      actions.add(
        const PopupMenuItem(
          value: _DashboardMenuAction.refresh,
          child: ListTile(
            leading: Icon(Icons.refresh),
            title: Text('Refresh'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
      );
    }
    if (widget.profile.isAdmin) {
      actions.add(
        const PopupMenuItem(
          value: _DashboardMenuAction.adminSettings,
          child: ListTile(
            leading: Icon(Icons.settings_outlined),
            title: Text('Admin Settings'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
      );
    } else if (widget.profile.role == 'client') {
      actions.add(
        const PopupMenuItem(
          value: _DashboardMenuAction.installationSelection,
          child: ListTile(
            leading: Icon(Icons.playlist_add_check_circle_outlined),
            title: Text('Installation Round Selection'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
      );
    }
    actions.add(
      const PopupMenuItem(
        value: _DashboardMenuAction.appearance,
        child: ListTile(
          leading: Icon(Icons.palette_outlined),
          title: Text('Appearance'),
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
    actions.add(
      const PopupMenuItem(
        value: _DashboardMenuAction.resetPassword,
        child: ListTile(
          leading: Icon(Icons.lock_reset_outlined),
          title: Text('Reset Own Password'),
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
    if (compact) {
      actions
        ..add(const PopupMenuDivider())
        ..add(
          const PopupMenuItem(
            value: _DashboardMenuAction.logout,
            child: ListTile(
              leading: Icon(Icons.logout),
              title: Text('Log Out'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        );
    }

    final initial = firstName.isEmpty ? '?' : firstName[0].toUpperCase();
    return PopupMenuButton<_DashboardMenuAction>(
      tooltip: 'Account menu',
      onSelected: handleDashboardMenuAction,
      itemBuilder: (context) => actions,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 10,
          vertical: compact ? 10 : 8,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 16,
              child: Text(initial, style: const TextStyle(fontSize: 14)),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: compact ? 78 : 120),
              child: Text(
                firstName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> openAppearanceDialog() async {
    final selectedThemeMode = await showDialog<ThemeMode>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Appearance'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _appearanceOption(
              dialogContext,
              mode: ThemeMode.system,
              title: 'System',
              subtitle: 'Follow device appearance',
              icon: Icons.settings_brightness_outlined,
            ),
            _appearanceOption(
              dialogContext,
              mode: ThemeMode.light,
              title: 'Light',
              icon: Icons.light_mode_outlined,
            ),
            _appearanceOption(
              dialogContext,
              mode: ThemeMode.dark,
              title: 'Dark',
              icon: Icons.dark_mode_outlined,
            ),
          ],
        ),
      ),
    );

    if (selectedThemeMode != null && mounted) {
      widget.onThemeModeChanged(selectedThemeMode);
    }
  }

  Widget _appearanceOption(
    BuildContext dialogContext, {
    required ThemeMode mode,
    required String title,
    required IconData icon,
    String? subtitle,
  }) {
    final isSelected = widget.themeMode == mode;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: isSelected ? const Icon(Icons.check) : null,
      selected: isSelected,
      onTap: () => Navigator.pop(dialogContext, mode),
    );
  }

  @override
  void initState() {
    super.initState();
    loadSites();
    updates.events.listen(handleUpdates);
    updates.connect(Supabase.instance.client, widget.profile.id);
  }

  final updates = DashboardUpdates();
  final openSite = ValueNotifier<Site?>(null);

  @override
  void dispose() {
    updates.dispose();
    openSite.dispose();
    super.dispose();
  }

  void handleUpdates(Set<SiteChange> changes) {
    if (!mounted || Supabase.instance.client.auth.currentUser?.id != widget.profile.id) return;
    final sitesChanged = changes.contains(SiteChange.sites);
    final roundsChanged = changes.contains(SiteChange.rounds);
    if (changes.contains(SiteChange.profile) ||
        (sitesChanged && widget.profile.role == 'site_manager')) {
      validationRequests.value++;
    }
    if (sitesChanged || roundsChanged || changes.contains(SiteChange.users) ||
        changes.contains(SiteChange.checklist)) {
      unawaited(loadSites(includeSelection: false));
    }
    if (roundsChanged || changes.contains(SiteChange.selection)) {
      unawaited(loadSelectionStatus());
    }
    if (widget.profile.isAdmin && changes.contains(SiteChange.unlock)) {
      unawaited(loadUnlockCount());
    }
  }

  List<Site> sites = [];
  bool hasLoadedOnce = false;
  bool isRefreshing = false;
  String? errorMessage;
  int requestVersion = 0;
  int selectionStatusRequest = 0;
  int unlockCountRequest = 0;
  int pendingUnlocks = 0;
  bool hasActiveRound = false;
  String? selectionStatus;
  SiteListControls siteListControls = const SiteListControls();

  List<Site> get visibleSites {
    final result = sites.where((site) {
      if (!siteListControls.matchesStatus(site.status)) return false;
      if (siteListControls.round == '__unassigned__' &&
          site.installationRoundId != null) {
        return false;
      }
      if (siteListControls.round != '__all__' &&
          siteListControls.round != '__unassigned__' &&
          site.installationRoundId != siteListControls.round) {
        return false;
      }
      if (siteListControls.assignment == '__assigned__' &&
          (widget.profile.role == 'site_manager'
              ? site.siteManagerId != widget.profile.id
              : site.siteManagerId == null)) {
        return false;
      }
      if (siteListControls.assignment == '__unassigned__' &&
          site.siteManagerId != null) {
        return false;
      }
      if (siteListControls.managerId != '__all__' &&
          site.siteManagerId != siteListControls.managerId) {
        return false;
      }
      return true;
    }).toList();

    int statusOrder(String status) => switch (status) {
      'completed' => 0,
      'in_progress' => 1,
      'pending' => 2,
      _ => 3,
    };

    result.sort((a, b) {
      final nameComparison = a.name.toLowerCase().compareTo(
        b.name.toLowerCase(),
      );
      switch (siteListControls.sort) {
        case 'name_desc':
          return -nameComparison;
        case 'status_cip':
          final statusComparison = statusOrder(a.status)
              .compareTo(statusOrder(b.status));
          return statusComparison == 0 ? nameComparison : statusComparison;
        case 'status_pic':
          final statusComparison = statusOrder(b.status)
              .compareTo(statusOrder(a.status));
          return statusComparison == 0 ? nameComparison : statusComparison;
        default:
          return nameComparison;
      }
    });
    return result;
  }

  Future<void> openSiteListControls() async {
    late List<InstallationRound> rounds;
    try {
      rounds = await InstallationRoundService().getRounds();
    } catch (error) {
      checkAccessFailure(error);
      if (mounted) {
        AppFeedback.show(
          context,
          'Could not load installation rounds.',
          type: AppFeedbackType.error,
        );
      }
      return;
    }
    if (!mounted) return;

    final normalizedControls = siteListControls.normalizedFor(
      sites: sites,
      rounds: rounds,
      profile: widget.profile,
    );
    if (!siteListControls.hasSameValuesAs(normalizedControls)) {
      setState(() => siteListControls = normalizedControls);
    }

    final content = SiteListControlsDialog(
      initial: normalizedControls,
      sites: sites,
      rounds: rounds,
      profile: widget.profile,
    );
    final screenWidth = MediaQuery.sizeOf(context).width;
    final updated = await showDialog<SiteListControls>(
      context: context,
      builder: (dialogContext) => screenWidth < 600
          ? Dialog.fullscreen(child: content)
          : Dialog(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: content,
              ),
            ),
    );
    if (updated != null && mounted) {
      setState(() => siteListControls = updated);
    }
  }

  int get totalSites => sites.length;

  int get selectedSites =>
      sites.where((site) => site.installationRoundId != null).length;

  int get notSelectedSites =>
      sites.where((site) => site.installationRoundId == null).length;

  int get pendingSites =>
      sites.where((site) => site.status == 'pending').length;

  int get inProgressSites =>
      sites.where((site) => site.status == 'in_progress').length;

  int get completedSites =>
      sites.where((site) => site.status == 'completed').length;

  void refreshSelectionActions() {
    if (!mounted) return;
    unawaited(loadSelectionStatus());
    if (widget.profile.isAdmin) unawaited(loadUnlockCount());
  }

  Future<void> loadUnlockCount() async {
    final request = ++unlockCountRequest;
    try {
      final count = await InstallationRoundService().countPendingUnlockRequests();
      if (!mounted || request != unlockCountRequest) return;
      setState(() => pendingUnlocks = count);
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted || request != unlockCountRequest) return;
      setState(() => pendingUnlocks = 0);
    }
  }

  Future<void> loadSelectionStatus() async {
    final currentRequest = ++selectionStatusRequest;
    try {
      final service = InstallationRoundService();
      final status = await service.getSelectionStatus();
      if (!mounted || currentRequest != selectionStatusRequest) return;
      setState(() {
        selectionStatus = status;
        if (status != 'draft') hasActiveRound = false;
      });
      if (widget.profile.role != 'client' || status != 'draft') return;
      final rounds = await service.getRounds();
      if (!mounted || currentRequest != selectionStatusRequest) return;
      setState(() => hasActiveRound = rounds.any((round) => round.isActive));
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted || currentRequest != selectionStatusRequest) return;
      setState(() {
        selectionStatus = null;
        hasActiveRound = false;
      });
    }
  }

  Widget buildSummaryCards() {
    final colorScheme = Theme.of(context).colorScheme;
    final summaries = [
      {
        'title': 'Total Sites',
        'value': totalSites,
        'color': colorScheme.onSurface,
        'icon': Icons.location_on,
      },
      {
        'title': 'Selected Sites',
        'value': selectedSites,
        'color': Theme.of(context).brightness == Brightness.dark
            ? Colors.tealAccent.shade100
            : Colors.teal.shade700,
        'icon': Icons.add_location_alt_rounded,
        'trailing': selectionStatus == 'confirmed'
            ? Tooltip(
                message: 'Installation priority selection is locked',
                child: Icon(
                  Icons.lock_rounded,
                  color: colorScheme.error,
                  size: 20,
                ),
              )
            : selectionStatus == 'draft'
            ? Tooltip(
                message: 'Installation priority selection is unlocked',
                child: Icon(
                  Icons.lock_open_rounded,
                  color: colorScheme.tertiary,
                  size: 20,
                ),
              )
            : null,
      },
      {
        'title': 'Non-Selected Sites',
        'value': notSelectedSites,
        'color': colorScheme.error,
        'icon': Icons.wrong_location_rounded,
      },
      {
        'title': 'Pending Sites',
        'value': pendingSites,
        'color': siteStatusColor(context, 'pending'),
        'icon': Icons.pending_actions_rounded,
      },
      {
        'title': 'In-Progress Sites',
        'value': inProgressSites,
        'color': siteStatusColor(context, 'in_progress'),
        'icon': Icons.handyman_rounded,
      },
      {
        'title': 'Completed Sites',
        'value': completedSites,
        'color': siteStatusColor(context, 'completed'),
        'icon': Icons.check_circle_rounded,
      },
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isShortViewport = MediaQuery.sizeOf(context).height < 520;
        final columns = constraints.maxWidth <= 750
            ? 2
            : constraints.maxWidth <= 1300
            ? 3
            : 6;
        const spacing = 12.0;

        final cardWidth =
            (constraints.maxWidth - (spacing * (columns - 1))) / columns;

        Widget buildCard(
          Map<String, Object?> summary, {
          required bool compact,
        }) {
          return SiteSummaryCard(
            title: summary['title'] as String,
            value: summary['value'] as int,
            color: summary['color'] as Color,
            icon: summary['icon'] as IconData,
            compact: compact,
            trailing: summary['trailing'] as Widget?,
          );
        }

        if (constraints.maxWidth <= 750 || isShortViewport) {
          return SizedBox(
            height: isShortViewport ? 94 : 82,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: summaries.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(width: spacing),
              itemBuilder: (context, index) => SizedBox(
                width: isShortViewport ? 160 : 178,
                child: buildCard(summaries[index], compact: true),
              ),
            ),
          );
        }

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: summaries
              .map(
                (summary) => SizedBox(
                  width: cardWidth,
                  child: buildCard(summary, compact: false),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget buildDashboardHeader({required bool compact}) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, compact ? 4 : 20, 16, compact ? 2 : 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Installation Overview',
                  style: compact
                      ? Theme.of(context).textTheme.titleMedium
                      : Theme.of(context).textTheme.headlineSmall,
                ),
                if (!compact) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Track site progress and installation status.',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void showAdminSettings() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          scrollable: true,
          title: const Text('Admin Settings'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.person_add_alt_1),
                title: const Text('Add User'),
                subtitle: const Text('Create a new user account'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  openUserForm();
                },
              ),
              ListTile(
                leading: const Icon(Icons.add_location_alt_outlined),
                title: const Text('Add Site'),
                subtitle: const Text('Create an installation site'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  openSiteForm();
                },
              ),
              ListTile(
                leading: const Icon(Icons.manage_accounts_outlined),
                title: const Text('Manage Users'),
                subtitle: const Text('Activate or deactivate accounts'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  showDialog<void>(
                    context: context,
                    builder: (_) => UserManagementDialog(
                      updates: updates,
                      currentProfile: widget.profile,
                      userService: userService,
                      siteService: siteService,
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.format_list_numbered),
                title: const Text('Installation Rounds'),
                subtitle: const Text('Configure rounds and site limits'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  openInstallationRounds();
                },
              ),
              ListTile(
                leading: const Icon(Icons.lock_open_outlined),
                title: const Text('Selection Unlock Requests'),
                subtitle: const Text(
                  'Review client requests to unlock selection',
                ),
                onTap: () {
                  Navigator.pop(dialogContext);
                  openUnlockRequests();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> openInstallationRounds() async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        final screenWidth = MediaQuery.of(dialogContext).size.width;
        final content = InstallationRoundsDialog(
          updates: updates,
          roundService: InstallationRoundService(),
        );
        if (screenWidth < 600) {
          return Dialog.fullscreen(child: content);
        }
        return Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: content,
          ),
        );
      },
    );
    if (mounted) await loadSites();
  }

  Future<void> openInstallationSelection() async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        final screenSize = MediaQuery.sizeOf(dialogContext);
        final content = InstallationSelectionDialog(
          updates: updates,
          onConfirmed: refreshSelectionActions,
          roundService: InstallationRoundService(),
          siteService: siteService,
        );
        if (screenSize.width < 600 || screenSize.height < 520) {
          return Dialog.fullscreen(child: SizedBox.expand(child: content));
        }
        return Dialog(
          child: SizedBox(
            width: screenSize.width - 64 < 1120 ? screenSize.width - 64 : 1120,
            height: screenSize.height * 0.88,
            child: content,
          ),
        );
      },
    );
    if (mounted) await loadSites();
  }

  Future<void> openUnlockRequests() async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        final screenWidth = MediaQuery.of(dialogContext).size.width;
        final content = SelectionUnlockRequestsDialog(
          updates: updates,
          onReviewed: refreshSelectionActions,
          roundService: InstallationRoundService(),
        );
        if (screenWidth < 600) {
          return Dialog.fullscreen(child: content);
        }
        return Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: content,
          ),
        );
      },
    );
    if (mounted) await loadSites();
  }

  Future<void> openUserForm() async {
    final result = await showDialog<NewUser>(
      context: context,
      builder: (dialogContext) {
        final screenWidth = MediaQuery.of(dialogContext).size.width;

        const form = UserForm();

        if (screenWidth < 600) {
          return Dialog.fullscreen(child: form);
        }

        return Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: form,
          ),
        );
      },
    );

    if (result == null || !mounted) return;

    try {
      await userService.createUser(result);

      if (!mounted) return;

      AppFeedback.show(
        context,
        'User invited successfully.',
        type: AppFeedbackType.success,
      );
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted) return;

      AppFeedback.show(
        context,
        'Failed to create user.',
        type: AppFeedbackType.error,
      );

    }
  }

  void reconcilePendingRead() {
    if (!isRefreshing) return;
    requestVersion++;
    isRefreshing = false;
    updates.invalidate(SiteChange.sites);
  }

  Future<void> showSiteDetails(Site original) async {
    openSite.value = original;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => ValueListenableBuilder<Site?>(
        valueListenable: openSite,
        builder: (_, site, child) {
          if (site == null) return const SizedBox.shrink();
          final canEditChecklist =
              widget.profile.isAdmin ||
              (widget.profile.role == 'site_manager' &&
              site.siteManagerId == widget.profile.id);

          final screenwidth = MediaQuery.of(dialogContext).size.width;

          final detailsView = SiteDetailsView(
            updates: updates,
            site: site,
            canEdit: canEditSites,
            canViewMedia: canEditChecklist || widget.profile.role == 'client',
            canEditChecklist: canEditChecklist,
            showAdminMetadata: widget.profile.isAdmin,
            siteService: siteService,
            onChecklistStatusChanged: (status) {
              if (!mounted) return;
              setState(() {
                // A site read started before this save may still be in flight.
                reconcilePendingRead();
                sites = sites
                    .map(
                      (existingSite) => existingSite.id == site.id
                          ? existingSite.copyWith(status: status)
                          : existingSite,
                    )
                    .toList();
              });
            },
            onEdit: () {
              Navigator.pop(dialogContext);
              openSiteForm(site: site);
            },
            onDelete: () => deleteSite(site, dialogContext),
            onAssignManager: () => assignSiteManager(site, dialogContext),
            onRemoveManager: () => removeSiteManager(site, dialogContext),
          );

          if (screenwidth < 600) {
            return Dialog.fullscreen(child: detailsView);
          }

          return Dialog(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: detailsView,
            ),
          );
        },
      ),
    );
    if (mounted) openSite.value = null;
  }

  Future<void> removeSiteManager(Site site, BuildContext detailsContext) async {
    late final Site currentSite;
    try {
      currentSite = await siteService.getSiteById(
        site.id,
        includeAdminMetadata: true,
      );
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted) return;
      AppFeedback.show(
        context,
        'Could not refresh site assignment.',
        type: AppFeedbackType.error,
      );
      return;
    }

    if (!mounted) return;
    if (currentSite.siteManagerId == null) {
      AppFeedback.show(
        context,
        'This site has no assigned manager.',
        type: AppFeedbackType.info,
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Site Manager?'),
        content: Text(
          'Remove ${currentSite.siteManagerName ?? 'the assigned manager'} '
          'from ${currentSite.name}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove Assignment'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await siteService.assignSiteManager(site.id, null);
      final updatedSite = await siteService.getSiteById(
        site.id,
        includeAdminMetadata: true,
      );
      if (!mounted) return;

      setState(() {
        reconcilePendingRead();
        sites = sites
            .map(
              (existingSite) => existingSite.id == updatedSite.id
                  ? updatedSite
                  : existingSite,
            )
            .toList();
      });
      if (detailsContext.mounted) Navigator.pop(detailsContext);
      AppFeedback.show(
        context,
        'Removed the site manager from ${updatedSite.name}.',
        type: AppFeedbackType.success,
      );
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted) return;
      AppFeedback.show(
        context,
        'Could not remove site manager.',
        type: AppFeedbackType.error,
      );
    }
  }

  Future<void> assignSiteManager(Site site, BuildContext detailsContext) async {
    late final List<UserProfile> managers;
    try {
      managers = (await userService.getProfiles())
          .where(
            (profile) => profile.role == 'site_manager' && profile.isActive,
          )
          .toList();
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted) return;
      AppFeedback.show(
        context,
        'Could not load site managers.',
        type: AppFeedbackType.error,
      );
      return;
    }

    if (!mounted) return;
    if (managers.isEmpty) {
      AppFeedback.show(
        context,
        'There are no active site managers.',
        type: AppFeedbackType.warning,
      );
      return;
    }

    var selectedManagerId =
        managers.any((profile) => profile.id == site.siteManagerId)
        ? site.siteManagerId
        : managers.first.id;

    final selectedManagerIdResult = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Assign Site Manager'),
          content: DropdownButtonFormField<String>(
            initialValue: selectedManagerId,
            decoration: const InputDecoration(
              labelText: 'Site Manager',
              border: OutlineInputBorder(),
            ),
            items: managers
                .map(
                  (profile) => DropdownMenuItem(
                    value: profile.id,
                    child: Text(profile.fullName),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value == null) return;
              setDialogState(() => selectedManagerId = value);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, selectedManagerId),
              child: const Text('Continue'),
            ),
          ],
        ),
      ),
    );

    if (selectedManagerIdResult == null || !mounted) return;

    late final Site currentSite;
    try {
      currentSite = await siteService.getSiteById(
        site.id,
        includeAdminMetadata: true,
      );
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted) return;
      AppFeedback.show(
        context,
        'Could not refresh site assignment.',
        type: AppFeedbackType.error,
      );
      return;
    }

    if (!mounted || currentSite.siteManagerId == selectedManagerIdResult)
      return;

    if (currentSite.siteManagerId != null) {
      final selectedManager = managers.firstWhere(
        (profile) => profile.id == selectedManagerIdResult,
      );
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Change Site Manager?'),
          content: Text(
            'Assign ${selectedManager.fullName} to ${currentSite.name}? '
            'This will replace ${currentSite.siteManagerName ?? 'the current manager'}.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Change Manager'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    try {
      await siteService.assignSiteManager(site.id, selectedManagerIdResult);
      final updatedSite = await siteService.getSiteById(
        site.id,
        includeAdminMetadata: true,
      );
      if (!mounted) return;

      setState(() {
        reconcilePendingRead();
        sites = sites
            .map(
              (existingSite) => existingSite.id == updatedSite.id
                  ? updatedSite
                  : existingSite,
            )
            .toList();
      });
      if (detailsContext.mounted) Navigator.pop(detailsContext);

      AppFeedback.show(
        context,
        'Assigned ${updatedSite.siteManagerName ?? 'site manager'} to ${updatedSite.name}.',
        type: AppFeedbackType.success,
      );
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted) return;
      AppFeedback.show(
        context,
        'Could not assign site manager.',
        type: AppFeedbackType.error,
      );
    }
  }

  Future<void> deleteSite(Site site, BuildContext detailsContext) async {
    late final Site currentSite;
    try {
      currentSite = await siteService.getSiteById(
        site.id,
        includeAdminMetadata: true,
      );
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted) return;
      AppFeedback.show(
        context,
        'Could not check site before deletion.',
        type: AppFeedbackType.error,
      );
      return;
    }

    if (!mounted) return;

    if (currentSite.installationRoundId != null ||
        currentSite.status != 'pending') {
      AppFeedback.show(
        context,
        'Only unselected sites with no installation progress can be deleted.',
        type: AppFeedbackType.warning,
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (confirmationContext) => AlertDialog(
        title: const Text('Delete Site?'),
        content: Text(
          'Delete "${currentSite.name}"? The site will be archived and hidden from the site list.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(confirmationContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(confirmationContext, true),
            child: const Text('Delete Site'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await siteService.deleteSite(site.id);
      if (!mounted) return;

      setState(() {
        reconcilePendingRead();
        sites.removeWhere((existingSite) => existingSite.id == site.id);
      });
      if (detailsContext.mounted) Navigator.pop(detailsContext);

      AppFeedback.show(
        context,
        'Site deleted successfully.',
        type: AppFeedbackType.success,
      );
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted) return;

      AppFeedback.show(
        context,
        'Could not delete site.',
        type: AppFeedbackType.error,
      );
    }
  }

  Future<void> loadSites({
    bool showRetrySuccess = false,
    bool includeSelection = true,
  }) async {
    if (includeSelection) refreshSelectionActions();
    final currentRequest = ++requestVersion;

    if (!mounted) return;

    if (hasLoadedOnce) {
      setState(() {
        isRefreshing = true;
        errorMessage = null;
      });
    } else {
      setState(() {
        errorMessage = null;
      });
    }

    try {
      final result = await siteService.getSites(
        includeAdminMetadata: widget.profile.isAdmin,
      );

      if (!mounted || currentRequest != requestVersion) return;

      setState(() {
        sites = result;
        hasLoadedOnce = true;
        errorMessage = null;
      });
      final previous = openSite.value;
      if (previous != null) {
        final current = result.where((s) => s.id == previous.id).firstOrNull;
        if (current == null || (widget.profile.role == 'site_manager' &&
            previous.siteManagerId == widget.profile.id &&
            current.siteManagerId != widget.profile.id)) {
          openSite.value = null;
          sessionRoutes.dismissProtectedRoutes();
        } else {
          openSite.value = current;
        }
      }
      if (showRetrySuccess) {
        AppFeedback.show(
          context,
          'Sites refreshed successfully.',
          type: AppFeedbackType.success,
        );
      }
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted || currentRequest != requestVersion) return;

      setState(() {
        errorMessage =
            'Failed to load sites.';
      });

    } finally {
      if (mounted && currentRequest == requestVersion) {
        setState(() {
          isRefreshing = false;
        });
      }
    }
  }

  // Form related Methods

  Future<void> openSiteForm({Site? site}) async {
    final result = await showDialog<Site>(
      context: context,
      builder: (dialogContext) {
        final screenWidth = MediaQuery.of(dialogContext).size.width;

        final form = SiteForm(site: site);

        if (screenWidth < 600) {
          return Dialog.fullscreen(child: form);
        }

        return Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: form,
          ),
        );
      },
    );

    // If user canceled of closed the form

    if (result == null || !mounted) return;

    try {
      late Site savedSite;

      if (site == null) {
        savedSite = await siteService.addSite(
          name: result.name,
          latitude: result.latitude,
          longitude: result.longitude,
        );
      } else {
        savedSite = await siteService.updateSite(result);
      }

      if (!mounted) return;

      setState(() {
        reconcilePendingRead();
        if (site == null) {
          sites = [...sites.where((s) => s.id != savedSite.id), savedSite];
        } else {
          final index = sites.indexWhere(
            (existingSite) => existingSite.id == savedSite.id,
          );
          if (index != -1) {
            sites[index] = savedSite;
          }
        }
      });

      AppFeedback.show(
        context,
        site == null
            ? 'Site created successfully.'
            : 'Site updated successfully.',
        type: AppFeedbackType.success,
      );
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted) return;

      AppFeedback.show(
        context,
        'Failed to save site data.',
        type: AppFeedbackType.error,
      );

    }
  }

  Future<void> logout() async {
    await Supabase.instance.client.auth.signOut();
    if (mounted) Navigator.pop(context);
  }

  Future<void> sendOwnPasswordReset() async {
    final email = Supabase.instance.client.auth.currentUser?.email;
    if (email == null || email.isEmpty) {
      AppFeedback.show(
        context,
        'Could not find the signed-in email.',
        type: AppFeedbackType.warning,
      );
      return;
    }

    try {
      if (kIsWeb) {
        await Supabase.instance.client.auth.resetPasswordForEmail(
          email,
          redirectTo: Uri.base.origin,
        );
      } else {
        await Supabase.instance.client.auth.resetPasswordForEmail(email);
      }
      if (!mounted) return;
      AppFeedback.show(
        context,
        'Password reset link sent. Check your email.',
        type: AppFeedbackType.success,
      );
    } on AuthException catch (error) {
      checkAccessFailure(error);
      if (!mounted) return;
      AppFeedback.show(
        context,
        'Could not send password reset link.',
        type: AppFeedbackType.error,
      );
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted) return;
      AppFeedback.show(
        context,
        'Could not send password reset link.',
        type: AppFeedbackType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredSites = visibleSites;
    final isShortViewport = MediaQuery.sizeOf(context).height < 520;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: isShortViewport ? 48 : null,
        title: const Text('WILBI RP Sites'),
        actions: [
          DashboardActionBadge(
            profile: widget.profile,
            sites: sites,
            pendingUnlocks: pendingUnlocks,
            selectionStatus: selectionStatus,
            hasActiveRound: hasActiveRound,
            onReview: openUnlockRequests,
            onSelect: openInstallationSelection,
            onAssignments: () => setState(() {
              siteListControls = SiteListControls.outstandingAssignments;
            }),
          ),
          buildProfileMenu(compact: MediaQuery.sizeOf(context).width < 600),
          if (MediaQuery.sizeOf(context).width >= 600) ...[
            IconButton(
              onPressed: loadSites,
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh',
            ),
            IconButton(
              onPressed: logout,
              icon: const Icon(Icons.logout),
              tooltip: 'Log Out',
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          if (!hasLoadedOnce && errorMessage != null)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppAlert(message: 'Failed to initially load sites.'),
                    const SizedBox(height: 12),
                    FilledButton.tonalIcon(
                      onPressed: () => loadSites(showRetrySuccess: true),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          else if (!hasLoadedOnce && errorMessage == null)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else ...[
            if (isRefreshing) const LinearProgressIndicator(),
            if (errorMessage != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: AppAlert(
                  message: 'Could not refresh site data. Showing previously loaded data.',
                  action: TextButton.icon(
                    onPressed: () => loadSites(showRetrySuccess: true),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ),
              ),
            buildDashboardHeader(compact: isShortViewport),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: buildSummaryCards(),
            ),

            Padding(
              padding: EdgeInsets.fromLTRB(16, isShortViewport ? 4 : 12, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Showing ${filteredSites.length} of ${sites.length} sites',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: openSiteListControls,
                    style: isShortViewport
                        ? TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          )
                        : null,
                    icon: Icon(
                      Icons.tune,
                      color: siteListControls.isDefault
                          ? null
                          : Theme.of(context).colorScheme.primary,
                    ),
                    label: const Text('Filter & sort'),
                  ),
                ],
              ),
            ),
            SizedBox(height: isShortViewport ? 4 : 16),
            if (filteredSites.isEmpty)
              const Expanded(
                child: Center(child: Text("No sites match these filters")),
              )
            else
              Expanded(
                child: ListView.builder(
                  itemCount: filteredSites.length,
                  itemBuilder: (context, index) {
                    final site = filteredSites[index];
                    return SiteListTile(
                      site: site,
                      showAdminMetadata: widget.profile.isAdmin,
                      onTap: () {
                        showSiteDetails(site);
                      },
                    );
                  },
                ),
              ),
          ],
        ],
      ),
    );
  }
}
