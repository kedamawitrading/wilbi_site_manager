/* This module defines the Site data model */

class Site {

    final String name;
    final double latitude;
    final double longitude;

    String? region;
    String status;

    Site({
        required this.name,
        required this.latitude,
        required this.longitude,
        this.region,
        this.status = 'pending',
    });


}