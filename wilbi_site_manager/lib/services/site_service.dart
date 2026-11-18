/* This module provides the site data asynchronously */

import '../models/site.dart';

class SiteService {

    bool failNextRequest = false;

    Future<List<Site>> getSites() async {

        await Future.delayed(const Duration(seconds: 5));

        if(failNextRequest) {
            failNextRequest = false;
            throw Exception('Simulated Network Failure');
        }

        return [
            Site(
                name: 'Bole',
                latitude: 8.98,
                longitude: 38.79,
                region: 'East Addis Ababa'
            ),
            Site(
                name: 'Megenagna',
                latitude: 9.02,
                longitude: 38.81,
                region: 'East Addis Ababa'
            ),
            Site(
                name: 'Mexico',
                latitude: 9.00,
                longitude: 38.74,
                region: 'Central Addis Ababa',
                status: 'completed'
            ),
            Site(
                name: 'CMC',
                latitude: 9.04,
                longitude: 38.85,
                region: null
            )

        ];

    }

}