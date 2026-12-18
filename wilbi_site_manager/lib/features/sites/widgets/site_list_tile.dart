import 'package:flutter/material.dart';
import 'package:wilbi_site_manager/models/site.dart';
import 'package:wilbi_site_manager/ui/widgets/site_status_badge.dart';

class SiteListTile extends StatelessWidget {
  final Site site;
  final VoidCallback onTap;

  const SiteListTile({super.key, required this.site, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final roundLabel = site.installationRound == null
        ? 'Not selected for Installation'
        : 'Round ${site.installationRound}';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: ListTile(
        leading: const Icon(Icons.location_on_outlined),
        title: Text(site.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(roundLabel),
            const SizedBox(height: 4),
            Text(
              '${site.latitude.toStringAsFixed(4)}, '
              '${site.longitude.toStringAsFixed(4)}', //Bug Fixed = latitude to longitude
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        trailing: SiteStatusBadge(status: site.status),
        onTap: onTap,
      ),
    );
  }
}
