import 'package:flutter/material.dart';

/// Shown only when the repository answered from the offline cache.
class StaleBanner extends StatelessWidget {
  const StaleBanner({super.key, required this.savedAt});

  final DateTime? savedAt;

  String get _age {
    final moment = savedAt;
    if (moment == null) return 'an earlier session';
    final difference = DateTime.now().difference(moment);
    if (difference.inMinutes < 1) return 'just now';
    if (difference.inHours < 1) return '${difference.inMinutes} min ago';
    if (difference.inDays < 1) return '${difference.inHours} h ago';
    return '${difference.inDays} d ago';
  }

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.secondaryContainer,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.history, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text('Showing saved data · $_age')),
        ],
      ),
    ),
  );
}
