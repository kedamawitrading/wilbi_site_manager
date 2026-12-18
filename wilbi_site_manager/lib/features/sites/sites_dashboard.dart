/* This module manages dashboard state and displays the UI */

import 'package:flutter/material.dart';
import 'package:wilbi_site_manager/features/sites/widgets/site_details_view.dart';
import 'package:wilbi_site_manager/features/sites/widgets/site_list_tile.dart';
import 'package:wilbi_site_manager/models/site.dart';
import 'package:wilbi_site_manager/services/site_service.dart';
import 'package:wilbi_site_manager/ui/widgets/site_summary_card_widget.dart';

class SitesDashboard extends StatefulWidget {
  const SitesDashboard({super.key});

  @override
  State<SitesDashboard> createState() => _SitesDashboardState();
}

class _SitesDashboardState extends State<SitesDashboard> {
  final SiteService siteService = SiteService();
  final bool canEditSites = false;

  @override
  void initState() {
    super.initState();
    //siteService.failNextRequest = true;
    loadSites();
  }

  List<Site> sites = [];
  bool hasLoadedOnce = false;
  bool isRefreshing = false;
  String? errorMessage;
  int requestVersion = 0;

  int get totalSites => sites.length;

  int get selectedSites =>
      sites.where((site) => site.installationRound != null).length;

  int get notSelectedSites =>
      sites.where((site) => site.installationRound == null).length;

  int get pendingSites =>
      sites.where((site) => site.status == 'pending').length;

  int get inProgressSites =>
      sites.where((site) => site.status == 'in_progress').length;

  int get completedSites =>
      sites.where((site) => site.status == 'completed').length;

  Widget buildSummaryCards() {
    final summaries = [
      {
        'title': 'Total Sites',
        'value': totalSites,
        'color': Colors.black,
        'icon': Icons.location_on,
      },
      {
        'title': 'Selected Sites',
        'value': selectedSites,
        'color': Colors.teal,
        'icon': Icons.add_location_alt_rounded,
      },
      {
        'title': 'Non-Selected Sites',
        'value': notSelectedSites,
        'color': Colors.red,
        'icon': Icons.wrong_location_rounded,
      },
      {
        'title': 'Pending Sites',
        'value': pendingSites,
        'color': Colors.orange,
        'icon': Icons.pending_actions_rounded,
      },
      {
        'title': 'In-Progress Sites',
        'value': inProgressSites,
        'color': Colors.blue,
        'icon': Icons.handyman_rounded,
      },
      {
        'title': 'Completed Sites',
        'value': completedSites,
        'color': Colors.green,
        'icon': Icons.check_circle_rounded,
      },
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth <= 750
            ? 2
            : constraints.maxWidth <= 1300
            ? 3
            : 6;
        const spacing = 12.0;

        final cardWidth =
            (constraints.maxWidth - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: summaries.map((summary) {
            return SizedBox(
              width: cardWidth,
              child: SiteSummaryCard(
                title: summary['title'] as String,
                value: summary['value'] as int,
                color: summary['color'] as Color,
                icon: summary['icon'] as IconData,
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget buildDashboardHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Installation Overview',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'Track site progress and installation status.',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void showSiteDetails(Site site) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final screenwidth = MediaQuery.of(dialogContext).size.width;

        final detailsView = SiteDetailsView(
          site: site,
          canEdit: canEditSites,
          onEdit: () {
            // To be Implmented
          },
        );

        if (screenwidth < 600) {
          return Dialog.fullscreen(child: detailsView);
        }

        return Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: detailsView,
          ),
        );
      },
    );
  }

  Future<void> loadSites() async {
    final currentRequest = ++requestVersion;

    if (!mounted) return;

    if (hasLoadedOnce) {
      setState(() {
        isRefreshing = true;
        errorMessage = null;
      });
    } else {
      setState(() {
        errorMessage = null;
      });
    }

    try {
      final result = await siteService.getSites();

      if (!mounted || currentRequest != requestVersion) return;

      setState(() {
        sites = result;
        hasLoadedOnce = true;
        errorMessage = null;
      });
    } catch (error) {
      if (!mounted || currentRequest != requestVersion) return;

      setState(() {
        errorMessage =
            'Failed to load sites: $error'; // Remove $error on production
      });

      debugPrint('Failed to load sites: $error');
    } finally {
      if (mounted && currentRequest == requestVersion) {
        setState(() {
          isRefreshing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("WILBI Site Manager"),
        actions: [
          IconButton(
            onPressed: () {
              //siteService.failNextRequest = true; // For Testing Only
              loadSites();
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          if (!hasLoadedOnce && errorMessage != null)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text("Failed to initially load sites"),
                    ElevatedButton(
                      onPressed: loadSites,
                      child: const Text("Retry"),
                    ),
                  ],
                ),
              ),
            )
          else if (!hasLoadedOnce && errorMessage == null)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else ...[
            if (isRefreshing) const LinearProgressIndicator(),
            if (errorMessage != null)
              MaterialBanner(
                content: const Text(
                  "Could not refresh sites data. Showing previously loaded data. ",
                ),
                actions: [
                  TextButton(onPressed: loadSites, child: const Text("Retry")),
                ],
              ),
            buildDashboardHeader(),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: buildSummaryCards(),
            ),

            const SizedBox(height: 16),
            if (sites.isEmpty)
              const Expanded(
                child: Center(child: Text("No installation sites found")),
              )
            else
              Expanded(
                child: ListView.builder(
                  itemCount: sites.length,
                  itemBuilder: (context, index) {
                    final site = sites[index];
                    return SiteListTile(
                      site: site,
                      onTap: () {
                        showSiteDetails(site);
                      },
                    );
                  },
                ),
              ),
          ],
        ],
      ),
    );
  }
}
