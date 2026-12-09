import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/ui/app_routes.dart';
import '../../core/ui/state_views.dart';
import 'entry_form_args.dart';
import 'reading_status.dart';
import 'shelf_model.dart';
import 'shelf_row.dart';
import 'widgets/shelf_entry_card.dart';

/// The collection: rows joined with the catalogue, filtered by status chips.
class ShelfScreen extends StatefulWidget {
  const ShelfScreen({super.key, this.onExplore});

  /// Switches the bottom navigation to Explore; null keeps the screen alone.
  final VoidCallback? onExplore;

  @override
  State<ShelfScreen> createState() => _ShelfScreenState();
}

class _ShelfScreenState extends State<ShelfScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final model = context.read<ShelfModel>();
      if (model.entries.isEmpty && !model.loading) {
        unawaited(model.load());
      }
    });
  }

  void _findBook() {
    final explore = widget.onExplore;
    if (explore != null) {
      explore();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Open Explore to find a book.')),
      );
    }
  }

  Future<void> _openForm(ShelfRow row) async {
    final saved = await Navigator.of(context).pushNamed<Object?>(
      Routes.entryForm,
      arguments: EntryFormArgs(entry: row.entry, book: row.book),
    );
    if (saved != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Reading updated.')));
    }
  }

  Future<void> _delete(ShelfRow row) async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this reading?'),
        content: Text(
          '${row.title} will be removed from your shelf on the server too.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (answer != true || !mounted) return;
    try {
      await context.read<ShelfModel>().delete(row.entry.id);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Removed from your shelf.')));
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(apiMessage(error))));
    }
  }

  void _onAction(ShelfRow row, ShelfAction action) {
    switch (action) {
      case ShelfAction.edit:
        unawaited(_openForm(row));
      case ShelfAction.delete:
        unawaited(_delete(row));
    }
  }

  void _openStats() {
    unawaited(Navigator.of(context).pushNamed(Routes.shelfStats));
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ShelfModel>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('My shelf'),
        actions: [
          IconButton(
            onPressed: _openStats,
            icon: const Icon(Icons.insights),
            tooltip: 'Reading stats',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _findBook,
        icon: const Icon(Icons.search),
        label: const Text('Find a book'),
      ),
      body: Column(
        children: [
          if (model.fromCache) StaleBanner(savedAt: model.savedAt),
          _chips(model),
          _summary(model),
          Expanded(child: _body(model)),
        ],
      ),
    );
  }

  Widget _chips(ShelfModel model) => SizedBox(
    height: 48,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      children: [
        _chip('All ${model.count}', model.filter == null, () {
          model.setFilter(null);
        }),
        for (final status in ReadingStatus.values)
          _chip(
            '${status.label} ${model.countOf(status)}',
            model.filter == status,
            () => model.setFilter(status),
          ),
      ],
    ),
  );

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    ),
  );

  Widget _summary(ShelfModel model) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(
        '${model.count} books · ${model.pagesRead} pages read · '
        '${model.pagesLeft} left',
        style: Theme.of(context).textTheme.labelMedium,
      ),
    ),
  );

  Widget _body(ShelfModel model) {
    if (model.loading && model.entries.isEmpty) {
      return const LoadingView(label: 'Loading your shelf...');
    }
    final error = model.error;
    if (error != null && model.entries.isEmpty) {
      return ErrorView(message: apiMessage(error), onRetry: model.retry);
    }
    if (model.rows.isEmpty) return _empty(model);
    return RefreshIndicator(
      onRefresh: model.refresh,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 600) return _grid(model, constraints);
          return _list(model);
        },
      ),
    );
  }

  Widget _empty(ShelfModel model) {
    final filter = model.filter;
    if (filter != null) {
      return EmptyView(
        title: 'Nothing is "${filter.label}"',
        message: 'The shelf has rows, but none in this status.',
        icon: Icons.filter_alt_off,
        actionLabel: 'Show all',
        onAction: () => model.setFilter(null),
      );
    }
    return EmptyView(
      title: 'Your shelf is empty',
      message: 'Search Open Library and add the first book you want to read.',
      icon: Icons.collections_bookmark_outlined,
      actionLabel: 'Find a book',
      onAction: _findBook,
    );
  }

  Widget _grid(ShelfModel model, BoxConstraints constraints) {
    final columns = (constraints.maxWidth / 380).floor().clamp(2, 3);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final extent = (170 * scale).clamp(170.0, 400.0).toDouble();
    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 88),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisExtent: extent,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: model.rows.length,
      itemBuilder: (context, index) => _card(model, model.rows[index]),
    );
  }

  Widget _list(ShelfModel model) => ListView.separated(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 88),
    itemCount: model.rows.length,
    separatorBuilder: (_, _) => const SizedBox(height: 8),
    itemBuilder: (context, index) => _card(model, model.rows[index]),
  );

  Widget _card(ShelfModel model, ShelfRow row) => ShelfEntryCard(
    row: row,
    deleting: model.isDeleting(row.entry.id),
    onTap: () => unawaited(_openForm(row)),
    onAction: (action) => _onAction(row, action),
  );
}
