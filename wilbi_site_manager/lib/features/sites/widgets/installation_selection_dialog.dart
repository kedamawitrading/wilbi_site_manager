import 'package:flutter/material.dart';
import 'package:wilbi_site_manager/models/installation_round.dart';
import 'package:wilbi_site_manager/models/site.dart';
import 'package:wilbi_site_manager/services/installation_round_service.dart';
import 'package:wilbi_site_manager/services/site_service.dart';

class InstallationSelectionDialog extends StatefulWidget {
  final InstallationRoundService roundService;
  final SiteService siteService;

  const InstallationSelectionDialog({
    super.key,
    required this.roundService,
    required this.siteService,
  });

  @override
  State<InstallationSelectionDialog> createState() =>
      _InstallationSelectionDialogState();
}

class _InstallationSelectionDialogState
    extends State<InstallationSelectionDialog> {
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

  bool get isConfirmed => selectionStatus == 'confirmed';
  bool get hasChanges => !_sameAssignments(assignments, savedAssignments);
  int get selectedCount => assignments.length;
  List<InstallationRound> get activeRounds =>
      rounds.where((round) => round.isActive).toList();

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });
    try {
      final loadedRounds = await widget.roundService.getRounds();
      final loadedSites = await widget.siteService.getSites();
      final selection = await widget.roundService.getSelectionState();
      final hasPendingUnlock =
          await widget.roundService.hasPendingUnlockRequest();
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
        unlockRequested = hasPendingUnlock;
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        errorMessage = 'Could not load the installation selection: $error';
        isLoading = false;
      });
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
    if (isConfirmed || isSaving) return;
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selection draft saved.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        errorMessage = 'Could not save the selection: $error';
        isSaving = false;
      });
    }
  }

  Future<void> confirmSelection() async {
    if (isConfirmed || isSaving) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm Installation Selection?'),
        content: const Text(
          'This confirms the complete site selection and locks it for both '
          'parties. Changes after confirmation require an unlock request and '
          'administrator approval.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Review'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm and Lock'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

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
      setState(() {
        selectionStatus = 'confirmed';
        confirmedAt = DateTime.now().toIso8601String();
        isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Installation selection confirmed.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        errorMessage = 'Could not confirm the selection: $error';
        isSaving = false;
      });
    }
  }

  Future<void> requestUnlock() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _UnlockRequestDialog(),
    );
    if (reason == null || !mounted) return;

    setState(() {
      isSaving = true;
      errorMessage = null;
    });
    try {
      await widget.roundService.requestUnlock(reason);
      if (!mounted) return;
      setState(() {
        unlockRequested = true;
        isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unlock request sent to an administrator.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        errorMessage = 'Could not request an unlock: $error';
        isSaving = false;
      });
    }
  }

  void setSiteRound(String siteId, String? roundId) {
    setState(() {
      if (roundId == null) {
        assignments.remove(siteId);
      } else {
        assignments[siteId] = roundId;
      }
    });
  }

  bool _sameAssignments(Map<String, String> left, Map<String, String> right) {
    if (left.length != right.length) return false;
    return left.entries.every((entry) => right[entry.key] == entry.value);
  }

  @override
  Widget build(BuildContext context) {
    final counts = assignedCounts;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Installation Round Selection'),
        leading: IconButton(
          tooltip: 'Close',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null && sites.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(errorMessage!),
                  ),
                  FilledButton(onPressed: loadData, child: const Text('Retry')),
                ],
              ),
            )
          : Column(
              children: [
                if (isConfirmed)
                  _SelectionBanner(
                    icon: Icons.lock_outline,
                    message: confirmedAt == null
                        ? 'Selection confirmed and locked.'
                        : 'Selection confirmed and locked on '
                              '${_formatDate(confirmedAt!)}.',
                  )
                else
                  _SelectionBanner(
                    icon: Icons.edit_note_outlined,
                    message: 'Draft selection: $selectedCount of '
                        '${sites.length} sites assigned. Save your draft or '
                        'confirm to lock it for both parties.',
                  ),
                if (errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Text(
                      errorMessage!,
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: activeRounds
                        .map(
                          (round) => Chip(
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
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Text('No active rounds are configured. Contact an administrator.'),
                  ),
                Expanded(
                  child: sites.isEmpty
                      ? const Center(child: Text('No sites are available.'))
                      : ListView.builder(
                          itemCount: sites.length,
                          itemBuilder: (context, index) {
                            final site = sites[index];
                            return Card(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 5,
                              ),
                              child: ListTile(
                                title: Text(site.name),
                                subtitle: site.cityName?.isNotEmpty == true
                                    ? Text(site.cityName!)
                                    : null,
                                trailing: SizedBox(
                                  width: 220,
                                  child: DropdownButtonFormField<String?>(
                                    initialValue: assignments[site.id],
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
                                            round.isActive
                                                ? round.name
                                                : '${round.name} (inactive)',
                                          ),
                                        ),
                                      ),
                                    ],
                                    onChanged: isConfirmed || isSaving
                                        ? null
                                        : (value) => setSiteRound(site.id, value),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      bottomNavigationBar: SafeArea(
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
  final String message;

  const _SelectionBanner({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Row(
        children: [
          Icon(icon),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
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
    return AlertDialog(
      title: const Text('Request Selection Unlock'),
      content: SizedBox(
        width: 440,
        child: Form(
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
      ),
      actions: [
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
    );
  }
}
