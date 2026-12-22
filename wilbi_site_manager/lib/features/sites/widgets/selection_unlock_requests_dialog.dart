import 'package:flutter/material.dart';
import 'package:wilbi_site_manager/services/installation_round_service.dart';

class SelectionUnlockRequestsDialog extends StatefulWidget {
  final InstallationRoundService roundService;

  const SelectionUnlockRequestsDialog({
    super.key,
    required this.roundService,
  });

  @override
  State<SelectionUnlockRequestsDialog> createState() =>
      _SelectionUnlockRequestsDialogState();
}

class _SelectionUnlockRequestsDialogState
    extends State<SelectionUnlockRequestsDialog> {
  List<Map<String, dynamic>> requests = [];
  bool isLoading = true;
  String? errorMessage;
  String? activeRequestId;

  @override
  void initState() {
    super.initState();
    loadRequests();
  }

  Future<void> loadRequests() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });
    try {
      final loaded = await widget.roundService.getPendingUnlockRequests();
      if (!mounted) return;
      setState(() {
        requests = loaded;
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        errorMessage = 'Could not load unlock requests: $error';
        isLoading = false;
      });
    }
  }

  Future<void> reviewRequest(
    Map<String, dynamic> request, {
    required bool approve,
  }) async {
    final reason = approve
        ? null
        : await showDialog<String>(
            context: context,
            builder: (_) => const _RejectionReasonDialog(),
          );
    if (!approve && reason == null) return;

    if (approve) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Approve Unlock Request?'),
          content: const Text(
            'Approval will unlock the installation selection. The client can '
            'then edit and confirm it again.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Approve and Unlock'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    final requestId = request['id'] as String;
    setState(() {
      activeRequestId = requestId;
      errorMessage = null;
    });
    try {
      await widget.roundService.reviewUnlockRequest(
        requestId: requestId,
        decision: approve ? 'approved' : 'rejected',
        reason: reason,
      );
      await loadRequests();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve
                ? 'Selection unlocked.'
                : 'Unlock request rejected.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        errorMessage = 'Could not review unlock request: $error';
        activeRequestId = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Selection Unlock Requests'),
      content: SizedBox(
        width: 560,
        height: 420,
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  if (errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        errorMessage!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  Expanded(
                    child: requests.isEmpty
                        ? const Center(child: Text('No pending requests.'))
                        : ListView.separated(
                            itemCount: requests.length,
                            separatorBuilder: (context, index) =>
                                const Divider(height: 24),
                            itemBuilder: (context, index) {
                              final request = requests[index];
                              final requester = request['requester'];
                              final name = requester is Map
                                  ? requester['full_name'] as String?
                                  : null;
                              final isReviewing =
                                  activeRequestId == request['id'];
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name ?? 'Client',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    request['request_reason'] as String,
                                  ),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 8,
                                    children: [
                                      OutlinedButton(
                                        onPressed: isReviewing
                                            ? null
                                            : () => reviewRequest(
                                                request,
                                                approve: false,
                                              ),
                                        child: const Text('Reject'),
                                      ),
                                      FilledButton(
                                        onPressed: isReviewing
                                            ? null
                                            : () => reviewRequest(
                                                request,
                                                approve: true,
                                              ),
                                        child: Text(
                                          isReviewing
                                              ? 'Reviewing...'
                                              : 'Approve and Unlock',
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              );
                            },
                          ),
                  ),
                ],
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

class _RejectionReasonDialog extends StatefulWidget {
  const _RejectionReasonDialog();

  @override
  State<_RejectionReasonDialog> createState() => _RejectionReasonDialogState();
}

class _RejectionReasonDialogState extends State<_RejectionReasonDialog> {
  final formKey = GlobalKey<FormState>();
  String reason = '';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reject Unlock Request'),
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
              labelText: 'Reason for rejection',
              border: OutlineInputBorder(),
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Enter a reason for rejecting the request.'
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
          child: const Text('Reject Request'),
        ),
      ],
    );
  }
}
