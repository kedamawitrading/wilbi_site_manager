import 'package:wilbi_site_manager/features/auth/session_validation.dart';
import 'package:wilbi_site_manager/features/sites/dashboard_updates.dart';
import 'package:flutter/material.dart';
import 'package:wilbi_site_manager/models/installation_round.dart';
import 'package:wilbi_site_manager/models/site.dart';
import 'package:wilbi_site_manager/features/sites/widgets/selection_policy_notice.dart';
import 'package:wilbi_site_manager/services/installation_round_service.dart';
import 'package:wilbi_site_manager/ui/widgets/app_feedback.dart';
import 'package:wilbi_site_manager/ui/widgets/app_alert.dart';
import 'package:wilbi_site_manager/services/site_service.dart';

class InstallationSelectionDialog extends StatefulWidget {
  final DashboardUpdates updates;
  final InstallationRoundService roundService;
  final SiteService siteService;
  final VoidCallback onConfirmed;

  const InstallationSelectionDialog({
    required this.updates,
    super.key,
    required this.roundService,
    required this.siteService,
    required this.onConfirmed,
  });

  @override
  State<InstallationSelectionDialog> createState() =>
      _InstallationSelectionDialogState();
}

class _InstallationSelectionDialogState
    extends State<InstallationSelectionDialog> with RemoteRefresh<InstallationSelectionDialog> {
  @override
  bool get holdRefresh => isLoading || isSaving || hasChanges;

  @override
  Future<void> refreshRemote() => loadData();

  List<InstallationRound> rounds = [];
  List<Site> sites = [];
  Map<String, String> assignments = {};
  Map<String, String> savedAssignments = {};
  String selectionStatus = 'draft';
  String? confirmedAt;
  String? errorMessage;
  bool isLoading = true;
  bool isSaving = false;
  bool unlockRequested = false;
  Map<String, dynamic>? latestUnlockRequest;

  bool get isConfirmed => selectionStatus == 'confirmed';
  bool get hasChanges => !_sameAssignments(assignments, savedAssignments);
  int get selectedCount => assignments.length;
  List<InstallationRound> get activeRounds =>
      rounds.where((round) => round.isActive).toList();

  @override
  void initState() {
    super.initState();
    listenFor(widget.updates, {SiteChange.sites, SiteChange.rounds, SiteChange.selection, SiteChange.unlock});
    loadData();
  }

  Future<void> loadData({bool showRetrySuccess = false}) async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });
    try {
      final loadedRounds = await widget.roundService.getRounds();
      final loadedSites = await widget.siteService.getSites();
      final selection = await widget.roundService.getSelectionState();
      final loadedUnlockRequest = await widget.roundService
          .getLatestUnlockRequest();
      if (!mounted) return;

      final loadedAssignments = <String, String>{};
      for (final site in loadedSites) {
        if (site.installationRoundId != null) {
          loadedAssignments[site.id] = site.installationRoundId!;
        }
      }
      setState(() {
        rounds = loadedRounds;
        sites = loadedSites;
        assignments = Map.of(loadedAssignments);
        savedAssignments = Map.of(loadedAssignments);
        selectionStatus = selection['status'] ?? 'draft';
        confirmedAt = selection['confirmed_at'];
        latestUnlockRequest = loadedUnlockRequest;
        unlockRequested = loadedUnlockRequest?['status'] == 'pending';
        isLoading = false;
      });
      if (showRetrySuccess) {
        AppFeedback.show(
          context,
          'Installation selection loaded successfully.',
          type: AppFeedbackType.success,
        );
      }
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted) return;
      setState(() {
        errorMessage = 'Could not load the installation selection.';
        isLoading = false;
      });
    } finally {
      resumeRefresh();
    }
  }

  Map<String, int> get assignedCounts {
    final result = <String, int>{};
    for (final roundId in assignments.values) {
      result.update(roundId, (count) => count + 1, ifAbsent: () => 1);
    }
    return result;
  }

  bool canChooseRound(Site site, InstallationRound round) {
    if (assignments[site.id] == round.id) return true;
    final assigned = assignedCounts[round.id] ?? 0;
    return assigned < round.targetSites;
  }

  Future<void> saveDraft() async {
    if (isLoading || isConfirmed || isSaving) return;
    setState(() {
      isSaving = true;
      errorMessage = null;
    });
    try {
      await widget.roundService.saveSelection(assignments);
      if (!mounted) return;
      setState(() {
        savedAssignments = Map.of(assignments);
        isSaving = false;
      });
      resumeRefresh();
      AppFeedback.show(
        context,
        'Selection draft saved.',
        type: AppFeedbackType.success,
      );
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted) return;
      setState(() {
        errorMessage = 'Could not save the selection.';
        isSaving = false;
      });
      resumeRefresh();
    }
  }

  Future<void> confirmSelection() async {
    if (isLoading || isConfirmed || isSaving) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final screenWidth = MediaQuery.of(dialogContext).size.width;
        const content = _ConfirmSelectionDialog();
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
    if (confirmed != true || !mounted || isLoading || isConfirmed) return;

    setState(() {
      isSaving = true;
      errorMessage = null;
    });
    try {
      if (hasChanges) {
        await widget.roundService.saveSelection(assignments);
        savedAssignments = Map.of(assignments);
      }
      await widget.roundService.confirmSelection();
      if (!mounted) return;
      widget.onConfirmed();
      setState(() {
        selectionStatus = 'confirmed';
        confirmedAt = DateTime.now().toIso8601String();
        isSaving = false;
      });
      resumeRefresh();
      AppFeedback.show(
        context,
        'Installation selection confirmed.',
        type: AppFeedbackType.success,
      );
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted) return;
      setState(() {
        errorMessage = 'Could not confirm the selection.';
        isSaving = false;
      });
      resumeRefresh();
    }
  }

  Future<void> requestUnlock() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final screenWidth = MediaQuery.of(dialogContext).size.width;
        const content = _UnlockRequestDialog();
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
    if (reason == null || !mounted || isLoading || !isConfirmed) return;

    setState(() {
      isSaving = true;
      errorMessage = null;
    });
    try {
      await widget.roundService.requestUnlock(reason);
      final latestRequest = await widget.roundService.getLatestUnlockRequest();
      if (!mounted) return;
      setState(() {
        latestUnlockRequest = latestRequest;
        unlockRequested = true;
        isSaving = false;
      });
      resumeRefresh();
      AppFeedback.show(
        context,
        'Unlock request sent to an administrator.',
        type: AppFeedbackType.success,
      );
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted) return;
      setState(() {
        errorMessage = 'Could not request an unlock.';
        isSaving = false;
      });
      resumeRefresh();
    }
  }

  void setSiteRound(String siteId, String? roundId) {
    if (!mounted || isLoading || isSaving || isConfirmed) return;
    setState(() {
      if (roundId == null) {
        assignments.remove(siteId);
      } else {
        assignments[siteId] = roundId;
      }
    });
    resumeRefresh();
  }

  bool _sameAssignments(Map<String, String> left, Map<String, String> right) {
    if (left.length != right.length) return false;
    return left.entries.every((entry) => right[entry.key] == entry.value);
  }

  @override
  Widget build(BuildContext context) {
    final counts = assignedCounts;
    return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Installation Round Selection',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : errorMessage != null && sites.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: AppAlert(
                        message: errorMessage!,
                        action: FilledButton.tonalIcon(
                          onPressed: () => loadData(showRetrySuccess: true),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                      ),
                    ),
                  )
                : _buildSelectionBody(counts),
          ),
          if (!isLoading && !(errorMessage != null && sites.isEmpty))
            _buildActions(),
        ],
    );
  }

  Widget _buildSelectionBody(Map<String, int> counts) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 840) {
          return Row(
            children: [
              SizedBox(
                width: 360,
                child: SingleChildScrollView(
                  child: _buildSelectionSummary(counts, compact: true),
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(child: _buildSiteList()),
            ],
          );
        }

        return Column(
          children: [
            SizedBox(
              height: constraints.maxHeight *
                  (MediaQuery.sizeOf(context).height < 520 ? 0.3 : 0.42),
              child: SingleChildScrollView(
                child: _buildSelectionSummary(counts, compact: true),
              ),
            ),
            Expanded(child: _buildSiteList()),
          ],
        );
      },
    );
  }

  Widget _buildSelectionSummary(
    Map<String, int> counts, {
    required bool compact,
  }) {
    final padding = compact ? 12.0 : 16.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(padding, compact ? 8 : 12, padding, 0),
          child: SelectionPolicyNotice(compact: compact),
        ),
        if (isConfirmed)
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: padding,
              vertical: compact ? 4 : 8,
            ),
            child: _SelectionBanner(
              icon: Icons.lock_outline,
              compact: compact,
              message: confirmedAt == null
                  ? 'Selection confirmed and locked.'
                  : 'Selection confirmed and locked on '
                        '${_formatDate(confirmedAt!)}.',
            ),
          )
        else
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: padding,
              vertical: compact ? 4 : 8,
            ),
            child: _SelectionBanner(
              icon: Icons.edit_note_outlined,
              compact: compact,
              message: 'Draft selection: $selectedCount of ${sites.length} '
                  'sites assigned. Save your draft or confirm to lock it for '
                  'both parties.',
            ),
          ),
        if (latestUnlockRequest != null)
          _UnlockRequestStatus(
            request: latestUnlockRequest!,
            isSelectionConfirmed: isConfirmed,
          ),
        if (errorMessage != null)
          Padding(
            padding: EdgeInsets.fromLTRB(padding, 8, padding, 0),
            child: AppAlert(message: errorMessage!),
          ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: padding, vertical: 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: activeRounds
                .map(
                  (round) => Chip(
                    visualDensity: compact ? VisualDensity.compact : null,
                    label: Text(
                      '${round.name}: ${counts[round.id] ?? 0} / '
                      '${round.targetSites}',
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        if (activeRounds.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: padding, vertical: 8),
            child: const Text(
              'No active rounds are configured. Contact an administrator.',
            ),
          ),
      ],
    );
  }

  Widget _buildSiteList() {
    if (isConfirmed) {
      return _ConfirmedSelectionTable(
        sites: sites
            .where((site) => assignments.containsKey(site.id))
            .toList(),
        assignments: assignments,
        rounds: rounds,
      );
    }
    if (sites.isEmpty) {
      return const Center(child: Text('No sites are available.'));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final useTrailingDropdown = constraints.maxWidth >= 560;
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
          itemCount: sites.length,
          itemBuilder: (context, index) {
            final site = sites[index];
            final dropdown = DropdownButtonFormField<String?>(
              initialValue: assignments[site.id],
              isExpanded: true,
              menuMaxHeight: 280,
              decoration: const InputDecoration(
                labelText: 'Installation round',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Not selected'),
                ),
                ...rounds.map(
                  (round) => DropdownMenuItem<String?>(
                    value: round.id,
                    enabled: canChooseRound(site, round),
                    child: Text(
                      round.isActive ? round.name : '${round.name} (inactive)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
              onChanged: isConfirmed || isSaving
                  ? null
                  : (value) => setSiteRound(site.id, value),
            );

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 5),
              child: useTrailingDropdown
                  ? ListTile(
                      title: Text(site.name),
                      subtitle: site.cityName?.isNotEmpty == true
                          ? Text(site.cityName!)
                          : null,
                      trailing: SizedBox(width: 220, child: dropdown),
                    )
                  : Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            site.name,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          if (site.cityName?.isNotEmpty == true) ...[
                            const SizedBox(height: 2),
                            Text(
                              site.cityName!,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                          const SizedBox(height: 8),
                          dropdown,
                        ],
                      ),
                    ),
            );
          },
        );
      },
    );
  }

  Widget _buildActions() {
    return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: isSaving
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: CircularProgressIndicator(),
                  ),
                )
              : isConfirmed
              ? Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: unlockRequested ? null : requestUnlock,
                    icon: const Icon(Icons.lock_open_outlined),
                    label: Text(
                      unlockRequested
                          ? 'Unlock Request Pending'
                          : 'Request Unlock',
                    ),
                  ),
                )
              : Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: hasChanges ? saveDraft : null,
                      child: const Text('Save Draft'),
                    ),
                    FilledButton.icon(
                      onPressed: selectedCount == 0 ? null : confirmSelection,
                      icon: const Icon(Icons.lock_outline),
                      label: const Text('Confirm Selection'),
                    ),
                  ],
                ),
        ),
    );
  }

  String _formatDate(String value) {
    final date = DateTime.tryParse(value)?.toLocal();
    if (date == null) return value;
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')} at '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }
}

class _SelectionBanner extends StatelessWidget {
  final IconData icon;
  final bool compact;
  final String message;

  const _SelectionBanner({
    required this.icon,
    required this.message,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 10 : 16),
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Row(
        children: [
          Icon(icon),
          SizedBox(width: compact ? 8 : 12),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }
}

class _ConfirmedSelectionTable extends StatelessWidget {
  final List<Site> sites;
  final Map<String, String> assignments;
  final List<InstallationRound> rounds;

  const _ConfirmedSelectionTable({
    required this.sites,
    required this.assignments,
    required this.rounds,
  });

  String roundNameFor(Site site) {
    final roundId = assignments[site.id];
    for (final round in rounds) {
      if (round.id == roundId) return round.name;
    }
    return 'Round unavailable';
  }

  @override
  Widget build(BuildContext context) {
    if (sites.isEmpty) {
      return const Center(child: Text('No confirmed site assignments found.'));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 640) {
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            itemCount: sites.length,
            itemBuilder: (context, index) {
              final site = sites[index];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: Text(site.name),
                  subtitle: Text(roundNameFor(site)),
                ),
              );
            },
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          children: [
            Card(
              clipBehavior: Clip.antiAlias,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Site')),
                  DataColumn(label: Text('Selected round')),
                ],
                rows: sites
                    .map(
                      (site) => DataRow(
                        cells: [
                          DataCell(
                            SizedBox(
                              width: constraints.maxWidth * 0.52,
                              child: Text(
                                site.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          DataCell(
                            SizedBox(
                              width: constraints.maxWidth * 0.28,
                              child: Text(
                                roundNameFor(site),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _UnlockRequestStatus extends StatelessWidget {
  final Map<String, dynamic> request;
  final bool isSelectionConfirmed;

  const _UnlockRequestStatus({
    required this.request,
    required this.isSelectionConfirmed,
  });

  @override
  Widget build(BuildContext context) {
    final status = request['status'] as String? ?? 'unknown';
    final reason = request['review_reason'] as String?;
    late final String label;
    late final IconData icon;
    switch (status) {
      case 'pending':
        label = 'Pending administrator review';
        icon = Icons.hourglass_top;
        break;
      case 'approved':
        label = isSelectionConfirmed
            ? 'Approved; selection has since been locked again'
            : 'Approved; selection unlocked';
        icon = isSelectionConfirmed ? Icons.lock_outline : Icons.lock_open;
        break;
      case 'rejected':
        label = 'Rejected';
        icon = Icons.info_outline;
        break;
      default:
        label = 'Status: $status';
        icon = Icons.info_outline;
        break;
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Latest unlock request: $label'),
                if (status == 'rejected' && reason?.isNotEmpty == true) ...[
                  const SizedBox(height: 4),
                  Text('Administrator explanation: $reason'),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UnlockRequestDialog extends StatefulWidget {
  const _UnlockRequestDialog();

  @override
  State<_UnlockRequestDialog> createState() => _UnlockRequestDialogState();
}

class _UnlockRequestDialogState extends State<_UnlockRequestDialog> {
  final formKey = GlobalKey<FormState>();
  String reason = '';

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Request Selection Unlock',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const SelectionPolicyNotice(compact: true),
          const SizedBox(height: 16),
          Form(
            key: formKey,
            child: TextFormField(
              autofocus: true,
              minLines: 3,
              maxLines: 6,
              maxLength: 2000,
              decoration: const InputDecoration(
                labelText: 'Reason for the request',
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter a reason for the request.'
                  : null,
              onSaved: (value) => reason = value!.trim(),
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;
                    formKey.currentState!.save();
                    Navigator.pop(context, reason);
                  },
                  child: const Text('Send Request'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmSelectionDialog extends StatelessWidget {
  const _ConfirmSelectionDialog();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Confirm Installation Selection?',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.pop(context, false),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const SelectionPolicyNotice(compact: true),
          const SizedBox(height: 16),
          const Text(
            'Confirming locks the complete selection. Any later change '
            'requires an unlock request and administrator approval.',
          ),
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Review'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Confirm and Lock'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
