import 'package:flutter/material.dart';
import 'package:wilbi_site_manager/models/site.dart';

class SiteDetailsView extends StatelessWidget {
  final Site site;
  final bool canEdit;
  final bool showAdminMetadata;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const SiteDetailsView({
    super.key,
    required this.site,
    required this.canEdit,
    this.showAdminMetadata = false,
    this.onEdit,
    this.onDelete,
  });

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
                    site.name,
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
              value: site.installationRoundLabel,
            ),
            _DetailedItem(label: 'Installation Status', value: site.status),
            _DetailedItem(label: 'Latitude', value: site.latitude.toString()),
            _DetailedItem(label: 'Longitude', value: site.longitude.toString()),
            _DetailedItem(
              label: 'City',
              value: site.cityName?.isNotEmpty == true
                  ? site.cityName!
                  : 'Not provided',
            ),
            _DetailedItem(
              label: 'Directions',
              value: site.directions?.isNotEmpty == true
                  ? site.directions!
                  : 'Not provided',
            ),
            if (showAdminMetadata) ...[
              _DetailedItem(
                label: 'Assigned Site Manager',
                value:
                    site.siteManagerName ??
                    (site.siteManagerId == null ? 'Not assigned' : 'Assigned'),
              ),
              _DetailedItem(
                label: 'Created',
                value: _formatDate(site.createdAt),
              ),
              _DetailedItem(
                label: 'Last Updated',
                value: _formatDate(site.updatedAt),
              ),
              _DetailedItem(
                label: 'Created By',
                value: site.createdByName ?? 'Not available',
              ),
              _DetailedItem(
                label: 'Updated By',
                value: site.updatedByName ?? 'Not available',
              ),
            ],
            if (canEdit) ...[
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Delete Site'),
                  ),
                  FilledButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit Site'),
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
