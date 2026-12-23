import 'package:flutter/material.dart';
import 'package:wilbi_site_manager/models/site.dart';
import 'package:wilbi_site_manager/features/sites/widgets/open_site_map_button.dart';
import 'package:wilbi_site_manager/ui/widgets/site_status_badge.dart';

class SiteListTile extends StatelessWidget {
  final Site site;
  final VoidCallback onTap;
  final bool showAdminMetadata;

  const SiteListTile({
    super.key,
    required this.site,
    required this.onTap,
    this.showAdminMetadata = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: ListTile(
        leading: const Icon(Icons.location_on_outlined),
        title: Text(site.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(site.installationRoundLabel),
            const SizedBox(height: 4),
            Text(
              '${site.latitude.toStringAsFixed(4)}, '
              '${site.longitude.toStringAsFixed(4)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (showAdminMetadata && site.siteManagerId != null)
              Text(
                site.siteManagerName ?? 'Site manager assigned',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            if (site.cityName?.isNotEmpty == true)
              Text(site.cityName!),
            if (site.directions?.isNotEmpty == true)
              Text(site.directions!, maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            OpenSiteMapButton(site: site, compact: true),
            SiteStatusBadge(status: site.status),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
