import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/ui/state_views.dart';
import 'reading_status.dart';
import 'shelf_model.dart';

/// Derived numbers from [ShelfModel]: counts, pages read, pages left and the
/// average rating. Every value is a getter with a test, not a `build()` loop.
class ShelfStatsScreen extends StatelessWidget {
  const ShelfStatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ShelfModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('Reading stats')),
      body: _body(context, model),
    );
  }

  Widget _body(BuildContext context, ShelfModel model) {
    if (model.loading && model.entries.isEmpty) {
      return const LoadingView(label: 'Adding up your pages...');
    }
    final error = model.error;
    if (error != null && model.entries.isEmpty) {
      return ErrorView(message: apiMessage(error), onRetry: model.retry);
    }
    if (model.entries.isEmpty) {
      return EmptyView(
        title: 'No numbers yet',
        message: 'Stats appear after the first book reaches your shelf.',
        icon: Icons.insights,
        actionLabel: 'Back to shelf',
        onAction: () => Navigator.of(context).pop(),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _stat(
          context,
          Icons.collections_bookmark,
          'On the shelf',
          '${model.count}',
        ),
        _stat(context, Icons.menu_book, 'Pages read', '${model.pagesRead}'),
        _stat(
          context,
          Icons.pending_actions,
          'Pages left',
          '${model.pagesLeft}',
        ),
        _stat(
          context,
          Icons.star_outline,
          'Average rating',
          model.averageRating?.toStringAsFixed(1) ?? 'No ratings',
        ),
        const SizedBox(height: 16),
        Text('By status', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final status in ReadingStatus.values)
          _statusBar(context, model, status),
      ],
    );
  }

  Widget _stat(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) => Card(
    child: ListTile(
      leading: Icon(icon),
      title: Text(label),
      trailing: Text(value, style: Theme.of(context).textTheme.titleMedium),
    ),
  );

  Widget _statusBar(
    BuildContext context,
    ShelfModel model,
    ReadingStatus status,
  ) {
    final count = model.countOf(status);
    final fraction = model.count == 0 ? 0.0 : count / model.count;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(status.label)),
              Text('$count'),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(value: fraction),
        ],
      ),
    );
  }
}
