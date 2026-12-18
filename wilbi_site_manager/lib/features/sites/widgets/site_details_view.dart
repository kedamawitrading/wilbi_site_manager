import 'package:flutter/material.dart';
import 'package:wilbi_site_manager/models/site.dart';

class SiteDetailsView extends StatelessWidget {
  final Site site;
  final bool canEdit;
  final VoidCallback? onEdit;

  const SiteDetailsView({
    super.key,
    required this.site,
    required this.canEdit,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final roundLabel = site.installationRound == null
        ? 'Not selected fot installation'
        : 'Round ${site.installationRound}';

    return Padding(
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

          _DetailedItem(label: 'Site ID', value: site.id),

          _DetailedItem(label: 'Latitude', value: site.latitude.toString()),

          _DetailedItem(label: 'Longitude', value: site.longitude.toString()),

          _DetailedItem(label: 'Installation Status', value: site.status),

          _DetailedItem(label: 'Installation Round', value: roundLabel),

          if (canEdit) ...[
            const SizedBox(height: 20),
            Align(
              alignment: AlignmentGeometry.centerRight,
              child: FilledButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit),
                label: const Text('Edit Site'),
              ),
            ),
          ],
        ],
      ),
    );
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
