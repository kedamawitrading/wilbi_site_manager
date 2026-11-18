/* This module manages dashboard state and displays the UI */

import 'package:flutter/material.dart';
import 'package:wilbi_site_manager/models/site.dart';
import 'package:wilbi_site_manager/services/site_service.dart';

class SitesDashboard extends StatefulWidget {
  const SitesDashboard({super.key});

  @override
  State<SitesDashboard> createState() => _SitesDashboardState();
}

class _SitesDashboardState extends State<SitesDashboard> {

    final SiteService siteService = SiteService();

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

    Future<void> loadSites() async {

        final currentRequest = ++requestVersion;

        if(!mounted) return;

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

            if(!mounted || currentRequest != requestVersion) return;

            setState(() {
              sites = result;
              hasLoadedOnce = true;
              errorMessage = null;
            });
            
        } catch (error) {

            if(!mounted || currentRequest != requestVersion) return;

            setState(() {
              errorMessage = 'Failed to load sites: $error'; // Remove $error on production
            });

            debugPrint( 'Failed to load sites: $error' );

        } finally { 

            if(mounted && currentRequest == requestVersion) {
                setState(() {
                  isRefreshing = false;
                });
            }

        }
       

    }

  @override
  Widget build(BuildContext context) {
    return Scaffold(

        appBar: AppBar(title: const Text("WILBI Site Manager"),
                        actions: [
                            IconButton(
                                onPressed: () {
                                    siteService.failNextRequest = true;
                                    loadSites();
                                },
                                icon: const Icon(Icons.refresh)
                            )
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
                                  ElevatedButton(onPressed: loadSites, child: const Text("Retry")),
                              ],
                          ),
                      ),
                    )
                else if(!hasLoadedOnce && errorMessage == null)
                    const Expanded(child: Center(child: CircularProgressIndicator()))
                else ...[
                    if(isRefreshing)
                        const LinearProgressIndicator(),
                        if(errorMessage != null)
                            MaterialBanner(
                                content: const Text("Could not refresh sites data. Showing previously loaded data. "), 
                                actions: [
                                    TextButton(onPressed: loadSites, child: const Text("Retry"))
                                ]),
                    if (sites.isEmpty)
                        const Expanded(
                          child: Center(
                              child: Text("No installation sites found"),
                          ),
                        )
                    else
                    Expanded(child: ListView.builder(
                        itemCount: sites.length,
                        itemBuilder: (context, index) {
                            final site = sites[index];
                            return ListTile(
                                title: Text(site.name),
                                subtitle: Text(site.region ?? "Region NA"),
                            );
                        }),
                    )
                ]
            ],
        ),
    );

  }
}