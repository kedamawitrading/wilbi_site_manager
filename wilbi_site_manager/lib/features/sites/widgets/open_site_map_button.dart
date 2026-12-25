import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wilbi_site_manager/models/site.dart';
import 'package:wilbi_site_manager/ui/widgets/app_feedback.dart';

class OpenSiteMapButton extends StatelessWidget {
  final Site site;
  final bool compact;
  final bool showLabel;

  const OpenSiteMapButton({
    super.key,
    required this.site,
    this.compact = false,
    this.showLabel = false,
  });

  Future<void> _openMap(BuildContext context) async {
    final coordinates = '${site.latitude},${site.longitude}';
    final uri = Uri.https(
      'www.google.com',
      '/maps/search/',
      {'api': '1', 'query': coordinates},
    );
    var opened = false;
    try {
      opened = await launchUrl(uri, webOnlyWindowName: '_blank');
    } catch (_) {
      opened = false;
    }
    if (!opened && context.mounted) {
      AppFeedback.show(
        context,
        'Could not open Google Maps.',
        type: AppFeedbackType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (compact) {
      if (showLabel) {
        return TextButton.icon(
          onPressed: () => _openMap(context),
          icon: const Icon(Icons.directions_outlined, size: 18),
          label: const Text('Map'),
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
        );
      }
      return IconButton(
        tooltip: 'Open location in Google Maps',
        onPressed: () => _openMap(context),
        icon: const Icon(Icons.directions_outlined),
      );
    }
    return OutlinedButton.icon(
      onPressed: () => _openMap(context),
      icon: const Icon(Icons.directions_outlined),
      label: const Text('Open in Google Maps'),
    );
  }
}
