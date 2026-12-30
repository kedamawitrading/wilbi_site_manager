import 'package:wilbi_site_manager/features/auth/session_validation.dart';
import 'site_photos.dart';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wilbi_site_manager/features/sites/dashboard_updates.dart';
import 'package:flutter/material.dart';
import 'package:wilbi_site_manager/models/site_checklist.dart';
import 'package:wilbi_site_manager/services/site_service.dart';
import 'package:wilbi_site_manager/ui/widgets/app_feedback.dart';
import 'package:wilbi_site_manager/ui/widgets/app_alert.dart';

class SiteChecklistPanel extends StatefulWidget {
  final DashboardUpdates updates;
  final String siteId;
  final bool canEdit;
  final SiteService siteService;
  final ValueChanged<String>? onSaved;

  const SiteChecklistPanel({
    required this.updates,
    super.key,
    required this.siteId,
    required this.canEdit,
    required this.siteService,
    this.onSaved,
  });

  @override
  State<SiteChecklistPanel> createState() => _SiteChecklistPanelState();
}

class _SiteChecklistPanelState extends State<SiteChecklistPanel> with RemoteRefresh<SiteChecklistPanel> {
  @override
  bool get holdRefresh => isLoading || isSaving || (checklist != null && savedChecklist?.hasSameValuesAs(checklist!) != true);

  @override
  Future<void> refreshRemote() => loadChecklist();

  SiteChecklist? checklist;
  SiteChecklist? savedChecklist;
  bool isLoading = true;
  bool isSaving = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    listenFor(widget.updates, {SiteChange.checklist});
    loadChecklist();
  }

  Future<void> loadChecklist({bool showRetrySuccess = false}) async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final result = await widget.siteService.getChecklist(widget.siteId);
      if (!mounted) return;

      setState(() {
        checklist = result;
        savedChecklist = result;
        isLoading = false;
      });
      if (showRetrySuccess) {
        AppFeedback.show(
          context,
          'Checklist loaded successfully.',
          type: AppFeedbackType.success,
        );
      }
    } catch (error) {
      checkAccessFailure(error);
      if (!mounted) return;

      setState(() {
        errorMessage = 'Could not load the installation checklist.';
        isLoading = false;
      });
    } finally {
      resumeRefresh();
    }
  }

  Future<void> saveChecklist() async {
    final current = checklist;
    if (current == null || savedChecklist?.hasSameValuesAs(current) == true) {
      return;
    }

    setState(() {
      isSaving = true;
      errorMessage = null;
    });

    try {
      if (current.completedItems == SiteChecklist.totalItems &&
          savedChecklist?.completedItems != SiteChecklist.totalItems) {
        final confirmed = await showPhotos(
          context,
          widget.siteId,
          widget.updates,
          completing: true,
        );
        if (!mounted) return;
        if (!confirmed) {
          setState(() => isSaving = false);
          return;
        }
      }
      final status = await widget.siteService.updateChecklist(
        widget.siteId,
        current,
      );
      if (!mounted) return;

      setState(() {
        savedChecklist = current;
        isSaving = false;
      });
      widget.onSaved?.call(status);
      AppFeedback.show(
        context,
        'Checklist saved.',
        type: AppFeedbackType.success,
      );
    } catch (e) {
      checkAccessFailure(e);
      if (!mounted) return;
      if (e is PostgrestException && e.message == 'minimum_images') {
        AppFeedback.show(context, minimumMessage, type: AppFeedbackType.error);
      }
      setState(() {
        errorMessage = 'Could not save the installation checklist.';
        isSaving = false;
      });
    } finally {
      resumeRefresh();
    }
  }

  void updateChecklist(SiteChecklist Function(SiteChecklist) update) {
    final current = checklist;
    if (current == null || isLoading || isSaving) return;
    setState(() => checklist = update(current));
    resumeRefresh();
  }

  Widget checklistItem({
    required String title,
    required bool value,
    required ValueChanged<bool?> onChanged,
  }) {
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(title),
      value: value,
      onChanged: widget.canEdit && !isSaving ? onChanged : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentChecklist = checklist;
    final hasUnsavedChanges =
        currentChecklist != null &&
        savedChecklist?.hasSameValuesAs(currentChecklist) != true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        const SizedBox(height: 12),
        Text(
          'Installation Checklist',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (isLoading)
          const Center(child: CircularProgressIndicator())
        else if (errorMessage != null && checklist == null)
          AppAlert(
            message: errorMessage!,
            action: TextButton(
              onPressed: () => loadChecklist(showRetrySuccess: true),
              child: const Text('Retry'),
            ),
          )
        else if (checklist != null) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  'Progress',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              Text(
                '${checklist!.completedItems} of '
                '${SiteChecklist.totalItems} complete',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: checklist!.progress,
            minHeight: 12,
            borderRadius: BorderRadius.circular(6),
          ),
          if (widget.canEdit && hasUnsavedChanges) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                isSaving ? 'Saving changes...' : 'Unsaved changes',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: Theme.of(context).colorScheme.primary),
              ),
            ),
          ],
          const SizedBox(height: 8),
          if (errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppAlert(
                message: errorMessage!,
                action: TextButton(
                  onPressed: isSaving ? null : saveChecklist,
                  child: const Text('Retry'),
                ),
              ),
            ),
          checklistItem(
            title: 'Old wayfinding sign dismantled',
            value: checklist!.oldWayfindingSignDismantled,
            onChanged: (value) => updateChecklist(
              (current) =>
                  current.copyWith(oldWayfindingSignDismantled: value ?? false),
            ),
          ),
          checklistItem(
            title: 'Old lightbox sign dismantled',
            value: checklist!.oldLightboxSignDismantled,
            onChanged: (value) => updateChecklist(
              (current) =>
                  current.copyWith(oldLightboxSignDismantled: value ?? false),
            ),
          ),
          checklistItem(
            title: 'New wayfinding sign mounted',
            value: checklist!.newWayfindingSignMounted,
            onChanged: (value) => updateChecklist(
              (current) =>
                  current.copyWith(newWayfindingSignMounted: value ?? false),
            ),
          ),
          checklistItem(
            title: 'New lightbox sign mounted',
            value: checklist!.newLightboxSignMounted,
            onChanged: (value) => updateChecklist(
              (current) =>
                  current.copyWith(newLightboxSignMounted: value ?? false),
            ),
          ),
          checklistItem(
            title: 'Electrical connection tested',
            value: checklist!.electricalConnectionTested,
            onChanged: (value) => updateChecklist(
              (current) =>
                  current.copyWith(electricalConnectionTested: value ?? false),
            ),
          ),
          checklistItem(
            title: 'Mounting and fitting tested',
            value: checklist!.mountingFittingTested,
            onChanged: (value) => updateChecklist(
              (current) =>
                  current.copyWith(mountingFittingTested: value ?? false),
            ),
          ),
          if (widget.canEdit)
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed:
                    isSaving ||
                        savedChecklist?.hasSameValuesAs(checklist!) == true
                    ? null
                    : saveChecklist,
                icon: isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: const Text('Save Checklist'),
              ),
            ),
        ],
      ],
    );
  }
}
