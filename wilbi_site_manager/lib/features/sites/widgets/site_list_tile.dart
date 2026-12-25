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
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 600;
        return Card(
          margin: EdgeInsets.symmetric(
            horizontal: isNarrow ? 12 : 24,
            vertical: 8,
          ),
          clipBehavior: Clip.antiAlias,
          child: isNarrow
              ? _buildNarrowTile(context)
              : _buildWideTile(context),
        );
      },
    );
  }

  Widget _buildWideTile(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.location_on_outlined),
      title: Text(site.name),
      subtitle: _buildSiteInformation(context),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          OpenSiteMapButton(site: site, compact: true),
          SiteStatusBadge(status: site.status),
        ],
      ),
      onTap: onTap,
    );
  }

  Widget _buildNarrowTile(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(Icons.location_on_outlined),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        site.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      _buildSiteInformation(context),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            Row(
              children: [
                Expanded(
                  child: Center(
                    child: OpenSiteMapButton(
                      site: site,
                      compact: true,
                      showLabel: true,
                    ),
                  ),
                ),
                const SizedBox(
                  height: 24,
                  child: VerticalDivider(width: 1),
                ),
                Expanded(
                  child: Center(child: SiteStatusBadge(status: site.status)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSiteInformation(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(site.installationRoundLabel, style: style),
        Text(
          '${site.latitude.toStringAsFixed(4)}, '
          '${site.longitude.toStringAsFixed(4)}',
          style: style,
        ),
        if (showAdminMetadata && site.siteManagerId != null)
          Text(
            site.siteManagerName ?? 'Site manager assigned',
            style: style,
          ),
        if (site.cityName?.isNotEmpty == true)
          Text(site.cityName!, style: style),
        if (site.directions?.isNotEmpty == true)
          Text(
            site.directions!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
      ],
    );
  }
}
