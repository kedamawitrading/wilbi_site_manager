import 'package:flutter/material.dart';
import 'package:wilbi_site_manager/models/installation_round.dart';
import 'package:wilbi_site_manager/services/installation_round_service.dart';

class InstallationRoundsDialog extends StatefulWidget {
  final InstallationRoundService roundService;

  const InstallationRoundsDialog({
    super.key,
    required this.roundService,
  });

  @override
  State<InstallationRoundsDialog> createState() =>
      _InstallationRoundsDialogState();
}

class _InstallationRoundsDialogState extends State<InstallationRoundsDialog> {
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
    loadConfiguration();
  }

  Future<void> loadConfiguration() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final loadedRounds = await widget.roundService.getRounds();
      final loadedStatus = await widget.roundService.getSelectionStatus();
      final loadedCounts = await widget.roundService.getAssignedSiteCounts();
      if (!mounted) return;

      setState(() {
        rounds = loadedRounds;
        selectionStatus = loadedStatus;
        assignedSiteCounts = loadedCounts;
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        errorMessage = 'Could not load installation rounds: $error';
        isLoading = false;
      });
    }
  }

  Future<void> createRound() async {
    final sequence = rounds.fold<int>(
      0,
      (highest, round) => round.sequence > highest ? round.sequence : highest,
    ) + 1;
    final input = await showDialog<_RoundInput>(
      context: context,
      builder: (_) => _RoundFormDialog(
        title: 'Add Installation Round',
        initialName: 'Round ${activeRounds.length + 1}',
        submitLabel: 'Create Round',
      ),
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
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not create round: $error')),
      );
    }
  }

  Future<void> editRound(InstallationRound round) async {
    final input = await showDialog<_RoundInput>(
      context: context,
      builder: (_) => _RoundFormDialog(
        title: 'Edit ${round.name}',
        initialName: round.name,
        initialTargetSites: round.targetSites,
        submitLabel: 'Save Changes',
      ),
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
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update round: $error')),
      );
    }
  }

  Future<void> deactivateRound(InstallationRound round) async {
    final assignedCount = assignedSiteCounts[round.id] ?? 0;
    if (activeRounds.length <= 2 || assignedCount > 0) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Deactivate Installation Round?'),
        content: Text(
          'Deactivate ${round.name}? The application will keep its historical record.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Deactivate'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await widget.roundService.deactivateRound(round.id);
      await loadConfiguration();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not deactivate round: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Installation Rounds'),
      content: SizedBox(
        width: 520,
        child: isLoading
            ? const SizedBox(
                height: 120,
                child: Center(child: CircularProgressIndicator()),
              )
            : errorMessage != null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(errorMessage!),
                  TextButton(
                    onPressed: loadConfiguration,
                    child: const Text('Retry'),
                  ),
                ],
              )
            : ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 460),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isLocked)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: Text(
                          'Selection is confirmed. Round configuration is locked.',
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          '${activeRounds.length} of 3 rounds configured. '
                          'Keep at least 2 rounds active.',
                        ),
                      ),
                    Expanded(
                      child: rounds.isEmpty
                          ? const Center(child: Text('No rounds configured.'))
                          : ListView.separated(
                              itemCount: rounds.length,
                              separatorBuilder: (_, _) =>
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
                                  contentPadding: EdgeInsets.zero,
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
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: createRound,
                          icon: const Icon(Icons.add),
                          label: const Text('Add Round'),
                        ),
                      ),
                  ],
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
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
  final String submitLabel;

  const _RoundFormDialog({
    required this.title,
    required this.initialName,
    this.initialTargetSites = 0,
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
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 400,
        child: Form(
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
                decoration: const InputDecoration(
                  labelText: 'Maximum Sites',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final count = int.tryParse(value ?? '');
                  if (count == null || count < 0) {
                    return 'Enter a whole number of 0 or more.';
                  }
                  return null;
                },
                onSaved: (value) => targetSites = int.parse(value!),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: submit, child: Text(widget.submitLabel)),
      ],
    );
  }
}
