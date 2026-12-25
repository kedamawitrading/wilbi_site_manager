import 'package:flutter/material.dart';

class SelectionPolicyNotice extends StatelessWidget {
  final bool compact;

  const SelectionPolicyNotice({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final padding = compact ? 12.0 : 16.0;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.primary.withOpacity(0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.verified_user_outlined,
            color: colors.onPrimaryContainer,
            size: compact ? 22 : 28,
          ),
          SizedBox(width: compact ? 10 : 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selection Policy',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: colors.onPrimaryContainer,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  compact
                      ? 'Only the client can edit a draft. Confirmation locks '
                            'the selection. The supplier and administrators '
                            'cannot edit it. An approved client unlock request '
                            'reopens editing only for the client.'
                      : 'Only the client can change selections while they are '
                            'in draft. Confirmation locks them for all users. '
                            'The supplier and system administrators cannot edit '
                            'the selection. The client must request an unlock; '
                            'an administrator may approve or reject it. Neither '
                            'decision gives the supplier or administrator '
                            'editing access. Approval only reopens editing for '
                            'the client.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onPrimaryContainer,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
