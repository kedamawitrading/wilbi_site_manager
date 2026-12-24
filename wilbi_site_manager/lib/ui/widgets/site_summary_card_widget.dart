import 'package:flutter/material.dart';

class SiteSummaryCard extends StatelessWidget {
  final String title;
  final int value;
  final Color color;
  final IconData icon;
  final bool compact;
  final Widget? trailing;

  const SiteSummaryCard({
    super.key,
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
    this.compact = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(compact ? 10 : 16),
        child: Row(
          children: [
            Icon(icon, color: color, size: compact ? 24 : 28),
            SizedBox(width: compact ? 8 : 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: compact
                        ? Theme.of(context).textTheme.bodySmall
                        : null,
                  ),
                  SizedBox(height: compact ? 2 : 6),
                  Text(
                    value.toString(),
                    style: (compact
                            ? Theme.of(context).textTheme.headlineSmall
                            : Theme.of(context).textTheme.headlineMedium)
                        ?.copyWith(color: color, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[
              SizedBox(width: compact ? 4 : 8),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}
