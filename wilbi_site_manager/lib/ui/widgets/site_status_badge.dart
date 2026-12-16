import 'package:flutter/material.dart';

class SiteStatusBadge extends StatelessWidget {
  final String status;

  const SiteStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final normalizedStatus = status.trim().toLowerCase();

    final Color color;
    final IconData icon;
    final String label;

    switch (normalizedStatus) {
      case 'selected':
        color = Colors.deepPurple;
        icon = Icons.add_location_alt_rounded;
        label = 'Selected';
        break;

      case 'non_selected':
        color = Colors.red;
        icon = Icons.wrong_location_rounded;
        label = 'Not Selected';
        break;

      case 'completed':
        color = Colors.green;
        icon = Icons.check_circle_rounded;
        label = 'Completed';
        break;

      case 'in_progress':
        color = Colors.blue;
        icon = Icons.handyman_rounded;
        label = 'In Progress';
        break;

      case 'pending':
        color = Colors.orange;
        icon = Icons.pending_actions_rounded;
        label = 'Pending';
        break;

      default:
        color = Theme.of(context).colorScheme.outline;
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
