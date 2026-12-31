import 'site_photos.dart';

import 'package:wilbi_site_manager/features/sites/dashboard_updates.dart';
import 'package:flutter/material.dart';
import 'package:wilbi_site_manager/features/sites/widgets/site_checklist_panel.dart';
import 'package:wilbi_site_manager/features/sites/widgets/open_site_map_button.dart';
import 'package:wilbi_site_manager/models/site.dart';
import 'package:wilbi_site_manager/services/site_service.dart';

class SiteDetailsView extends StatefulWidget {
  final DashboardUpdates updates;
  final Site site;
  final bool canEdit;
  final bool canEditChecklist, canViewMedia;
  final bool showAdminMetadata;
  final SiteService siteService;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onAssignManager;
  final VoidCallback? onRemoveManager;
  final ValueChanged<String>? onChecklistStatusChanged;

  const SiteDetailsView({
    required this.updates,
    super.key,
    required this.site,
    required this.canEdit,
    required this.siteService,
    this.canViewMedia = false,
    this.canEditChecklist = false,
    this.showAdminMetadata = false,
    this.onEdit,
    this.onDelete,
    this.onAssignManager,
    this.onRemoveManager,
    this.onChecklistStatusChanged,
  });

  @override
  State<SiteDetailsView> createState() => _SiteDetailsViewState();
}

class _SiteDetailsViewState extends State<SiteDetailsView> {
  late String currentStatus;

  @override
  void initState() {
    super.initState();
    currentStatus = widget.site.status;
  }

  @override
  void didUpdateWidget(covariant SiteDetailsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.site != widget.site) {
      currentStatus = widget.site.status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.site.name,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 12),
            _DetailedItem(
              label: 'Installation Round',
              value: widget.site.installationRoundLabel,
            ),
            _DetailedItem(label: 'Installation Status', value: currentStatus),
            _DetailedItem(
              label: 'Latitude',
              value: widget.site.latitude.toString(),
            ),
            _DetailedItem(
              label: 'Longitude',
              value: widget.site.longitude.toString(),
            ),
            _DetailedItem(
              label: 'City',
              value: widget.site.cityName?.isNotEmpty == true
                  ? widget.site.cityName!
                  : 'Not provided',
            ),
            _DetailedItem(
              label: 'Directions',
              value: widget.site.directions?.isNotEmpty == true
                  ? widget.site.directions!
                  : 'Not provided',
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: OpenSiteMapButton(site: widget.site),
            ),
            if (widget.canViewMedia)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => showPhotos(context, widget.site.id, widget.updates),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Site photographs'),
                ),
              ),
            SiteChecklistPanel(
              updates: widget.updates,
              siteId: widget.site.id,
              canEdit: widget.canEditChecklist,
              siteService: widget.siteService,
              onSaved: (status) {
                setState(() => currentStatus = status);
                widget.onChecklistStatusChanged?.call(status);
              },
            ),
            if (widget.showAdminMetadata) ...[
              _DetailedItem(
                label: 'Assigned Site Manager',
                value:
                    widget.site.siteManagerName ??
                    (widget.site.siteManagerId == null
                        ? 'Not assigned'
                        : 'Assigned'),
              ),
              _DetailedItem(
                label: 'Created',
                value: _formatDate(widget.site.createdAt),
              ),
              _DetailedItem(
                label: 'Last Updated',
                value: _formatDate(widget.site.updatedAt),
              ),
              _DetailedItem(
                label: 'Created By',
                value: widget.site.createdByName ?? 'Not available',
              ),
              _DetailedItem(
                label: 'Updated By',
                value: widget.site.updatedByName ?? 'Not available',
              ),
            ],
            if (widget.canEdit) ...[
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (widget.site.siteManagerId != null)
                    OutlinedButton.icon(
                      onPressed: widget.onRemoveManager,
                      icon: const Icon(Icons.person_remove_outlined),
                      label: const Text('Remove Manager'),
                    ),
                  OutlinedButton.icon(
                    onPressed: widget.onAssignManager,
                    icon: const Icon(Icons.assignment_ind_outlined),
                    label: Text(
                      widget.site.siteManagerId == null
                          ? 'Assign Manager'
                          : 'Change Manager',
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete Site',
                    onPressed: widget.onDelete,
                    color: Theme.of(context).colorScheme.error,
                    icon: const Icon(Icons.delete_outline),
                  ),
                  IconButton(
                    tooltip: 'Edit Site',
                    onPressed: widget.onEdit,
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime? value) {
    if (value == null) return 'Not available';
    final local = value.toLocal();
    return '${local.year}-${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }
}

class _DetailedItem extends StatelessWidget {
  final String label;
  final String value;

  const _DetailedItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
