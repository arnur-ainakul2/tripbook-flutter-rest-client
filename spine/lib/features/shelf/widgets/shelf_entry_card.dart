import 'package:flutter/material.dart';

import '../../books/widgets/book_cover.dart';
import '../shelf_row.dart';

enum ShelfAction { edit, delete }

/// One row of the shelf: cover, title, status, progress, actions.
class ShelfEntryCard extends StatelessWidget {
  const ShelfEntryCard({
    super.key,
    required this.row,
    required this.onTap,
    required this.onAction,
    this.deleting = false,
  });

  final ShelfRow row;
  final VoidCallback onTap;
  final ValueChanged<ShelfAction> onAction;
  final bool deleting;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entry = row.entry;
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover(
                coverId: row.coverId,
                title: row.title,
                width: 48,
                height: 72,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            row.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                        if (row.catalogueStale)
                          const Tooltip(
                            message: 'Catalogue offline: saved details',
                            child: Icon(Icons.cloud_off, size: 16),
                          ),
                        if (deleting)
                          const Padding(
                            padding: EdgeInsets.only(left: 6),
                            child: SizedBox(
                              height: 14,
                              width: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        else
                          PopupMenuButton<ShelfAction>(
                            tooltip: 'Row actions',
                            iconSize: 20,
                            padding: EdgeInsets.zero,
                            onSelected: onAction,
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: ShelfAction.edit,
                                child: Text('Edit reading'),
                              ),
                              PopupMenuItem(
                                value: ShelfAction.delete,
                                child: Text('Delete'),
                              ),
                            ],
                          ),
                      ],
                    ),
                    Text(
                      row.authorsLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    _statusChip(theme),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(value: row.progressFraction),
                    const SizedBox(height: 3),
                    Text(
                      row.progressLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall,
                    ),
                    if (entry.rating != null)
                      Text(
                        'Rated ${entry.rating}/5',
                        style: theme.textTheme.labelSmall,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusChip(ThemeData theme) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: theme.colorScheme.secondaryContainer,
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(
      row.statusLabel,
      style: theme.textTheme.labelSmall?.copyWith(
        color: theme.colorScheme.onSecondaryContainer,
      ),
    ),
  );
}
