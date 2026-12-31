import 'package:flutter/material.dart';
import 'package:wilbi_site_manager/models/installation_round.dart';
import 'package:wilbi_site_manager/models/site.dart';
import 'package:wilbi_site_manager/models/user_profile.dart';

const _allValue = '__all__';
const _unassignedValue = '__unassigned__';
const _assignedValue = '__assigned__';

class SiteListControls {
  static const unfinished = '__unfinished__';
  static const outstandingAssignments = SiteListControls(
    status: unfinished,
    assignment: _assignedValue,
  );

  bool matchesStatus(String value) => switch (status) {
    _allValue => true,
    unfinished => value == 'pending' || value == 'in_progress',
    _ => status == value,
  };

  final String status;
  final String round;
  final String assignment;
  final String managerId;
  final String sort;

  const SiteListControls({
    this.status = _allValue,
    this.round = _allValue,
    this.assignment = _allValue,
    this.managerId = _allValue,
    this.sort = 'name_asc',
  });

  bool get isDefault =>
      status == _allValue &&
      round == _allValue &&
      assignment == _allValue &&
      managerId == _allValue &&
      sort == 'name_asc';

  bool hasSameValuesAs(SiteListControls other) =>
      status == other.status &&
      round == other.round &&
      assignment == other.assignment &&
      managerId == other.managerId &&
      sort == other.sort;

  SiteListControls normalizedFor({
    required List<Site> sites,
    required List<InstallationRound> rounds,
    required UserProfile profile,
  }) {
    final roundIds = {
      _allValue,
      _unassignedValue,
      ...rounds.map((round) => round.id),
    };
    final managerIds = {
      _allValue,
      ...sites.map((site) => site.siteManagerId).whereType<String>(),
    };
    final assignmentValues = {
      _allValue,
      if (profile.isAdmin || profile.role == 'site_manager') _assignedValue,
      if (profile.isAdmin) _unassignedValue,
    };

    return SiteListControls(
      status: _validOrDefault(
        status,
        {
          _allValue, 'completed', 'in_progress', 'pending',
          if (profile.role == 'site_manager') unfinished,
        },
        _allValue,
      ),
      round: _validOrDefault(round, roundIds, _allValue),
      assignment: _validOrDefault(assignment, assignmentValues, _allValue),
      managerId: _validOrDefault(managerId, managerIds, _allValue),
      sort: _validOrDefault(
        sort,
        const {'name_asc', 'name_desc', 'status_cip', 'status_pic'},
        'name_asc',
      ),
    );
  }
}

String _validOrDefault(String value, Set<String> validValues, String fallback) =>
    validValues.contains(value) ? value : fallback;

class SiteListControlsDialog extends StatefulWidget {
  final SiteListControls initial;
  final List<Site> sites;
  final List<InstallationRound> rounds;
  final UserProfile profile;

  const SiteListControlsDialog({
    super.key,
    required this.initial,
    required this.sites,
    required this.rounds,
    required this.profile,
  });

  @override
  State<SiteListControlsDialog> createState() =>
      _SiteListControlsDialogState();
}

class _SiteListControlsDialogState extends State<SiteListControlsDialog> {
  late String status;
  late String round;
  late String assignment;
  late String managerId;
  late String sort;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial.normalizedFor(
      sites: widget.sites,
      rounds: widget.rounds,
      profile: widget.profile,
    );
    status = initial.status;
    round = initial.round;
    assignment = initial.assignment;
    managerId = initial.managerId;
    sort = initial.sort;
  }

  List<Site> get managers {
    final byId = <String, Site>{};
    for (final site in widget.sites) {
      if (site.siteManagerId != null) byId[site.siteManagerId!] = site;
    }
    return byId.values.toList()
      ..sort((a, b) => (a.siteManagerName ?? '').toLowerCase().compareTo(
        (b.siteManagerName ?? '').toLowerCase(),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.profile.isAdmin;
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Filter and sort sites',
                      style: Theme.of(context).textTheme.titleLarge),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _dropdown(
              label: 'Installation status',
              value: status,
              onChanged: (value) => setState(() => status = value!),
              items: [
                const DropdownMenuItem(value: _allValue, child: Text('All statuses')),
                if (widget.profile.role == 'site_manager')
                  const DropdownMenuItem(
                    value: SiteListControls.unfinished,
                    child: Text('Pending or in progress'),
                  ),
                const DropdownMenuItem(value: 'completed', child: Text('Completed')),
                const DropdownMenuItem(value: 'in_progress', child: Text('In Progress')),
                const DropdownMenuItem(value: 'pending', child: Text('Pending')),
              ],
            ),
            const SizedBox(height: 12),
            _dropdown(
              label: 'Installation round',
              value: round,
              onChanged: (value) => setState(() => round = value!),
              items: [
                const DropdownMenuItem(
                  value: _allValue,
                  child: Text('All rounds'),
                ),
                const DropdownMenuItem(
                  value: _unassignedValue,
                  child: Text('Not selected'),
                ),
                ...widget.rounds.map((round) => DropdownMenuItem(
                      value: round.id,
                      child: Text(round.name),
                    )),
              ],
            ),
            if (isAdmin) ...[
              const SizedBox(height: 12),
              _dropdown(
                label: 'Manager assignment',
                value: assignment,
                onChanged: (value) => setState(() => assignment = value!),
                items: const [
                  DropdownMenuItem(value: _allValue, child: Text('All sites')),
                  DropdownMenuItem(
                    value: _assignedValue,
                    child: Text('Assigned'),
                  ),
                  DropdownMenuItem(
                    value: _unassignedValue,
                    child: Text('Not assigned'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _dropdown(
                label: 'Site manager',
                value: managerId,
                onChanged: (value) => setState(() => managerId = value!),
                items: [
                  const DropdownMenuItem(
                    value: _allValue,
                    child: Text('Any manager'),
                  ),
                  ...managers.map((site) => DropdownMenuItem(
                        value: site.siteManagerId!,
                        child: Text(site.siteManagerName ?? 'Site manager'),
                      )),
                ],
              ),
            ] else if (widget.profile.role == 'site_manager') ...[
              const SizedBox(height: 12),
              _dropdown(
                label: 'Manager assignment',
                value: assignment,
                onChanged: (value) => setState(() => assignment = value!),
                items: const [
                  DropdownMenuItem(value: _allValue, child: Text('All sites')),
                  DropdownMenuItem(
                    value: _assignedValue,
                    child: Text('Assigned to me'),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            _dropdown(
              label: 'Sort by',
              value: sort,
              onChanged: (value) => setState(() => sort = value!),
              items: const [
                DropdownMenuItem(value: 'name_asc', child: Text('Location name (A to Z)')),
                DropdownMenuItem(value: 'name_desc', child: Text('Location name (Z to A)')),
                DropdownMenuItem(value: 'status_cip', child: Text('Status (Completed, In Progress, Pending)')),
                DropdownMenuItem(value: 'status_pic', child: Text('Status (Pending, In Progress, Completed)')),
              ],
            ),
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                TextButton(
                  onPressed: () => setState(() {
                    status = _allValue;
                    round = _allValue;
                    assignment = _allValue;
                    managerId = _allValue;
                    sort = 'name_asc';
                  }),
                  child: const Text('Clear'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(
                    context,
                    SiteListControls(
                      status: status,
                      round: round,
                      assignment: assignment,
                      managerId: managerId,
                      sort: sort,
                    ),
                  ),
                  child: const Text('Apply'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _dropdown({
    required String label,
    required String value,
    required ValueChanged<String?> onChanged,
    required List<DropdownMenuItem<String>> items,
  }) => DropdownButtonFormField<String>(
        initialValue: value,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        isExpanded: true,
        items: items,
        onChanged: onChanged,
      );
}
