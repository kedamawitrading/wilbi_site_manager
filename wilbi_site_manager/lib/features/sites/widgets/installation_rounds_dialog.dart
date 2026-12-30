import 'package:wilbi_site_manager/features/auth/session_validation.dart';
import 'package:wilbi_site_manager/features/sites/dashboard_updates.dart';
import 'package:flutter/material.dart';
import 'package:wilbi_site_manager/models/installation_round.dart';
import 'package:wilbi_site_manager/services/installation_round_service.dart';
import 'package:wilbi_site_manager/ui/widgets/app_feedback.dart';
import 'package:wilbi_site_manager/ui/widgets/app_alert.dart';

class InstallationRoundsDialog extends StatefulWidget {
  final DashboardUpdates updates;
  final InstallationRoundService roundService;

  const InstallationRoundsDialog({
    required this.updates,
    super.key,
    required this.roundService,
  });

  @override
  State<InstallationRoundsDialog> createState() =>
      _InstallationRoundsDialogState();
}

class _InstallationRoundsDialogState extends State<InstallationRoundsDialog> with RemoteRefresh<InstallationRoundsDialog> {
  @override
  bool get holdRefresh => isLoading;

  @override
  Future<void> refreshRemote() => loadConfiguration();

  List<InstallationRound> rounds = [];
  Map<String, int> assignedSiteCounts = {};
  bool isLoading = true;
  String? selectionStatus;
  String? errorMessage;

  List<InstallationRound> get activeRounds =>
      rounds.where((round) => round.isActive).toList();

  bool get isLocked => selectionStatus == 'confirmed';

  @override
  void initState() {
    super.initState();
    listenFor(widget.updates, {SiteChange.sites, SiteChange.rounds, SiteChange.selection});
    loadConfiguration();
  }

  int _version = 0;

  Future<void> loadConfiguration({bool showRetrySuccess = false}) async {
    if (!mounted) return;
    final current = ++_version;
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final loadedRounds = await widget.roundService.getRounds();
      final loadedStatus = await widget.roundService.getSelectionStatus();
      final loadedCounts = await widget.roundService.getAssignedSiteCounts();
      if (!mounted || current != _version) return;

      setState(() {
        rounds = loadedRounds;
        selectionStatus = loadedStatus;
        assignedSiteCounts = loadedCounts;
        isLoading = false;
      });
      if (showRetrySuccess) {
        AppFeedback.show(
          context,
          'Installation rounds loaded successfully.',
          type: AppFeedbackType.success,
        );
      }
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted || current != _version) return;
      setState(() {
        errorMessage = 'Could not load installation rounds.';
        isLoading = false;
      });
    } finally {
      resumeRefresh();
    }
  }

  Future<void> createRound() async {
    final sequence = rounds.fold<int>(
      0,
      (highest, round) => round.sequence > highest ? round.sequence : highest,
    ) + 1;
    final input = await showDialog<_RoundInput>(
      context: context,
      builder: (dialogContext) {
        final screenWidth = MediaQuery.of(dialogContext).size.width;
        final content = _RoundFormDialog(
          title: 'Add Installation Round',
          initialName: 'Round ${activeRounds.length + 1}',
          submitLabel: 'Create Round',
        );
        if (screenWidth < 600) return Dialog.fullscreen(child: content);
        return Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: content,
          ),
        );
      },
    );
    if (input == null || !mounted) return;

    try {
      await widget.roundService.createRound(
        name: input.name,
        sequence: sequence,
        targetSites: input.targetSites,
      );
      await loadConfiguration();
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted) return;
      AppFeedback.show(
        context,
        'Could not create round.',
        type: AppFeedbackType.error,
      );
    }
  }

  Future<void> editRound(InstallationRound round) async {
    final input = await showDialog<_RoundInput>(
      context: context,
      builder: (dialogContext) {
        final screenWidth = MediaQuery.of(dialogContext).size.width;
        final content = _RoundFormDialog(
          title: 'Edit ${round.name}',
          initialName: round.name,
          initialTargetSites: round.targetSites,
          minimumTargetSites: assignedSiteCounts[round.id] ?? 0,
          submitLabel: 'Save Changes',
        );
        if (screenWidth < 600) return Dialog.fullscreen(child: content);
        return Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: content,
          ),
        );
      },
    );
    if (input == null || !mounted) return;

    try {
      await widget.roundService.updateRound(
        id: round.id,
        name: input.name,
        targetSites: input.targetSites,
      );
      await loadConfiguration();
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted) return;
      AppFeedback.show(
        context,
        'Could not update round.',
        type: AppFeedbackType.error,
      );
    }
  }

  Future<void> deactivateRound(InstallationRound round) async {
    final assignedCount = assignedSiteCounts[round.id] ?? 0;
    if (activeRounds.length <= 2 || assignedCount > 0) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final screenWidth = MediaQuery.of(dialogContext).size.width;
        final content = _DeactivateRoundDialog(roundName: round.name);
        if (screenWidth < 600) return Dialog.fullscreen(child: content);
        return Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: content,
          ),
        );
      },
    );
    if (confirmed != true || !mounted) return;

    try {
      await widget.roundService.deactivateRound(round.id);
      await loadConfiguration();
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted) return;
      AppFeedback.show(
        context,
        'Could not deactivate round.',
        type: AppFeedbackType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 20, top: 12, right: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Installation Rounds',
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
            if (isLoading)
              const SizedBox(
                height: 160,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (errorMessage != null)
              Padding(
                padding: const EdgeInsets.all(20),
                child: AppAlert(
                  message: errorMessage!,
                  action: TextButton(
                    onPressed: () =>
                        loadConfiguration(showRetrySuccess: true),
                    child: const Text('Retry'),
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 460),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Text(
                        isLocked
                            ? 'Selection is confirmed. Round configuration is locked.'
                            : '${activeRounds.length} of 3 rounds configured. '
                                  'Keep at least 2 rounds active.',
                      ),
                    ),
                    SizedBox(
                      height: 320,
                      child: rounds.isEmpty
                          ? const Center(child: Text('No rounds configured.'))
                          : ListView.separated(
                              itemCount: rounds.length,
                              separatorBuilder: (context, index) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final round = rounds[index];
                                final assignedCount =
                                    assignedSiteCounts[round.id] ?? 0;
                                final canDeactivate =
                                    !isLocked &&
                                    round.isActive &&
                                    activeRounds.length > 2 &&
                                    assignedCount == 0;

                                return ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  title: Text(round.name),
                                  subtitle: Text(
                                    round.isActive
                                        ? '$assignedCount / ${round.targetSites} sites assigned'
                                        : 'Inactive',
                                  ),
                                  trailing: round.isActive
                                      ? Wrap(
                                          spacing: 4,
                                          children: [
                                            IconButton(
                                              tooltip: 'Edit round',
                                              onPressed: isLocked
                                                  ? null
                                                  : () => editRound(round),
                                              icon: const Icon(Icons.edit_outlined),
                                            ),
                                            IconButton(
                                              tooltip: assignedCount > 0
                                                  ? 'Remove assigned sites first'
                                                  : activeRounds.length <= 2
                                                  ? 'At least two rounds must remain active'
                                                  : 'Deactivate round',
                                              onPressed: canDeactivate
                                                  ? () => deactivateRound(round)
                                                  : null,
                                              icon: const Icon(
                                                Icons.do_not_disturb_on_outlined,
                                              ),
                                            ),
                                          ],
                                        )
                                      : null,
                                );
                              },
                            ),
                    ),
                    if (!isLocked && activeRounds.length < 3)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.icon(
                            onPressed: createRound,
                            icon: const Icon(Icons.add),
                            label: const Text('Add Round'),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
    );
  }
}

class _RoundInput {
  final String name;
  final int targetSites;

  const _RoundInput({required this.name, required this.targetSites});
}

class _RoundFormDialog extends StatefulWidget {
  final String title;
  final String initialName;
  final int initialTargetSites;
  final int minimumTargetSites;
  final String submitLabel;

  const _RoundFormDialog({
    required this.title,
    required this.initialName,
    this.initialTargetSites = 0,
    this.minimumTargetSites = 0,
    required this.submitLabel,
  });

  @override
  State<_RoundFormDialog> createState() => _RoundFormDialogState();
}

class _RoundFormDialogState extends State<_RoundFormDialog> {
  final formKey = GlobalKey<FormState>();
  late String name;
  late int targetSites;

  @override
  void initState() {
    super.initState();
    name = widget.initialName;
    targetSites = widget.initialTargetSites;
  }

  void submit() {
    if (!formKey.currentState!.validate()) return;
    formKey.currentState!.save();
    Navigator.pop(
      context,
      _RoundInput(name: name.trim(), targetSites: targetSites),
    );
  }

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
              Expanded(
                child: Text(
                  widget.title,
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
          const SizedBox(height: 16),
          Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: widget.initialName,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Round Name',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a round name.'
                      : null,
                  onSaved: (value) => name = value!.trim(),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  initialValue: widget.initialTargetSites.toString(),
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Maximum Sites',
                    border: const OutlineInputBorder(),
                    helperText: widget.minimumTargetSites == 0
                        ? null
                        : 'At least ${widget.minimumTargetSites} sites are currently assigned.',
                  ),
                  validator: (value) {
                    final count = int.tryParse(value ?? '');
                    if (count == null || count < 0) {
                      return 'Enter a whole number of 0 or more.';
                    }
                    if (count < widget.minimumTargetSites) {
                      return 'Capacity cannot be lower than the current assigned site count.';
                    }
                    return null;
                  },
                  onSaved: (value) => targetSites = int.parse(value!),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                FilledButton(onPressed: submit, child: Text(widget.submitLabel)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DeactivateRoundDialog extends StatelessWidget {
  final String roundName;

  const _DeactivateRoundDialog({required this.roundName});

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
                  'Deactivate Installation Round?',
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
          Text(
            'Deactivate $roundName? The application will keep its historical record.',
          ),
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Deactivate'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
