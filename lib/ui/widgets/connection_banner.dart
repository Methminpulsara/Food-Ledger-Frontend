import 'package:flutter/material.dart';

class ConnectionBanner extends StatelessWidget {
  const ConnectionBanner({super.key, required this.isOnline, required this.pendingCount});

  final bool isOnline;
  final int pendingCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final background = isOnline ? const Color(0xFFEAF7EF) : const Color(0xFFFFF4E5);
    final foreground = isOnline ? const Color(0xFF176B3A) : const Color(0xFF8A4B08);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Icon(isOnline ? Icons.cloud_done_outlined : Icons.cloud_off_outlined, color: foreground, size: 19),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              isOnline ? 'Online · backend connected' : 'Offline mode · using saved data',
              style: theme.textTheme.bodySmall?.copyWith(color: foreground, fontWeight: FontWeight.w600),
            ),
          ),
          if (pendingCount > 0)
            Text('$pendingCount pending', style: theme.textTheme.labelMedium?.copyWith(color: foreground)),
        ],
      ),
    );
  }
}
