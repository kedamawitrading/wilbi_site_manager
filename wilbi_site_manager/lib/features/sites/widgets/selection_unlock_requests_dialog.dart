import 'package:wilbi_site_manager/features/auth/session_validation.dart';
import 'package:wilbi_site_manager/features/sites/dashboard_updates.dart';
import 'package:flutter/material.dart';
import 'package:wilbi_site_manager/features/sites/widgets/selection_policy_notice.dart';
import 'package:wilbi_site_manager/services/installation_round_service.dart';
import 'package:wilbi_site_manager/ui/widgets/app_feedback.dart';
import 'package:wilbi_site_manager/ui/widgets/app_alert.dart';

class SelectionUnlockRequestsDialog extends StatefulWidget {
  final DashboardUpdates updates;
  final InstallationRoundService roundService;
  final VoidCallback onReviewed;

  const SelectionUnlockRequestsDialog({
    required this.updates,
    super.key,
    required this.roundService,
    required this.onReviewed,
  });

  @override
  State<SelectionUnlockRequestsDialog> createState() =>
      _SelectionUnlockRequestsDialogState();
}

class _SelectionUnlockRequestsDialogState
    extends State<SelectionUnlockRequestsDialog> with RemoteRefresh<SelectionUnlockRequestsDialog> {
  @override
  bool get holdRefresh => isLoading || activeRequestId != null;

  @override
  Future<void> refreshRemote() => loadRequests();

  List<Map<String, dynamic>> requests = [];
  bool isLoading = true;
  String? errorMessage;
  String? activeRequestId;

  @override
  void initState() {
    super.initState();
    listenFor(widget.updates, {SiteChange.unlock});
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
      checkAccessFailure(error);
      if (!mounted) return;
      setState(() {
        errorMessage = 'Could not load unlock requests.';
        isLoading = false;
      });
    } finally {
      resumeRefresh();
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
            builder: (dialogContext) {
              final screenWidth = MediaQuery.of(dialogContext).size.width;
              const content = _RejectionReasonDialog();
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
    if (!mounted || (!approve && reason == null)) return;

    if (approve) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          final screenWidth = MediaQuery.of(dialogContext).size.width;
          const content = _ApproveUnlockDialog();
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
      if (!mounted) return;
      activeRequestId = null;
      widget.onReviewed();
      await loadRequests();
      if (!mounted) return;
      AppFeedback.show(
        context,
        approve ? 'Selection unlocked.' : 'Unlock request rejected.',
        type: approve ? AppFeedbackType.success : AppFeedbackType.warning,
      );
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted) return;
      setState(() {
        errorMessage = 'Could not review unlock request.';
        activeRequestId = null;
      });
      resumeRefresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context).size;
    final height = screen.width < 600 ? screen.height : screen.height * 0.72;
    return SizedBox(
      width: 560,
      height: height,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 20, top: 12, right: 12),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Selection Unlock Requests',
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
          ),
          const Divider(height: 1),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const SelectionPolicyNotice(compact: true),
                        const SizedBox(height: 12),
                        if (errorMessage != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: AppAlert(message: errorMessage!),
                          ),
                        Expanded(
                          child: requests.isEmpty
                              ? const Center(
                                  child: Text('No pending requests.'),
                                )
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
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
          ),
        ],
      ),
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
                  'Reject Unlock Request',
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
                labelText: 'Reason for rejection',
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter a reason for rejecting the request.'
                  : null,
              onSaved: (value) => reason = value!.trim(),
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
                FilledButton(
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;
                    formKey.currentState!.save();
                    Navigator.pop(context, reason);
                  },
                  child: const Text('Reject Request'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ApproveUnlockDialog extends StatelessWidget {
  const _ApproveUnlockDialog();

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
                  'Approve Unlock Request?',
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
            'Approval unlocks the selection for client edits. The client can '
            'then confirm it again.',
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
                  child: const Text('Approve and Unlock'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
