import 'package:flutter/material.dart';

Color siteStatusColor(BuildContext context, String status) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return switch (status.trim().toLowerCase()) {
    'completed' => isDark ? Colors.green.shade300 : Colors.green.shade700,
    'in_progress' => isDark ? Colors.blue.shade300 : Colors.blue.shade700,
    'pending' => isDark ? Colors.orange.shade300 : Colors.orange.shade800,
    _ => Theme.of(context).colorScheme.outline,
  };
}

class SiteStatusBadge extends StatelessWidget {
  final String status;

  const SiteStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final normalizedStatus = status.trim().toLowerCase();

    final color = siteStatusColor(context, normalizedStatus);
    final IconData icon;
    final String label;

    switch (normalizedStatus) {
      case 'completed':
        icon = Icons.check_circle_rounded;
        label = 'Completed';
        break;

      case 'in_progress':
        icon = Icons.handyman_rounded;
        label = 'In Progress';
        break;

      case 'pending':
        icon = Icons.pending_actions_rounded;
        label = 'Pending';
        break;

      default:
        icon = Icons.help_outline;
        label = status.isEmpty ? 'Unknown' : status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
