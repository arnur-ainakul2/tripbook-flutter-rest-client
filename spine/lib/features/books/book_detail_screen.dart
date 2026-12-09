import 'dart:async';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/api_exception.dart';
import '../../core/ui/app_routes.dart';
import '../../core/ui/state_views.dart';
import '../shelf/entry_form_args.dart';
import '../shelf/reading_entry.dart';
import '../shelf/shelf_model.dart';
import '../shelf/shelf_row.dart';
import 'book.dart';
import 'book_repository.dart';
import 'widgets/book_cover.dart';

/// One work: the search snapshot first, the work document when it arrives.
///
/// The shelf card is the join: a catalogue book (`BookRepository`) and the
/// user's row (`ShelfModel`) meet on this screen, and [ShelfRow] derives the
/// remaining pages in the model, not in `build()`.
class BookDetailScreen extends StatefulWidget {
  const BookDetailScreen({super.key, required this.book});

  final Book book;

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  late Book _book;
  bool _loading = true;
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    _book = widget.book;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_loadWork());
    });
  }

  Future<void> _loadWork() async {
    final repository = context.read<BookRepository>();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final fresh = await repository.work(_book.key, base: _book);
      if (!mounted) return;
      setState(() {
        _book = _book.mergeWork(fresh);
        _loading = false;
      });
    } on BadResponseException catch (error) {
      log(error.message, name: 'book.badResponse');
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  /// The device feature beyond the photo: hand the work to the browser.
  Future<void> _openOnOpenLibrary() async {
    final uri = Uri.https('openlibrary.org', '/works/${_book.key}');
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No browser answered the link.')),
      );
    }
  }

  Future<void> _openForm(ReadingEntry? entry) async {
    final saved = await Navigator.of(context).pushNamed<Object?>(
      Routes.entryForm,
      arguments: EntryFormArgs(entry: entry, book: _book),
    );
    if (saved != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            entry == null ? 'Added to your shelf.' : 'Reading updated.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final entry = context.watch<ShelfModel>().entryFor(_book.key);
    final theme = Theme.of(context);
    final error = _error;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Book'),
        actions: [
          IconButton(
            onPressed: () => unawaited(_openOnOpenLibrary()),
            icon: const Icon(Icons.open_in_new),
            tooltip: 'Open on Open Library',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (_loading) const LinearProgressIndicator(),
          if (error != null) _errorBanner(error),
          const SizedBox(height: 12),
          _header(theme),
          const SizedBox(height: 20),
          _shelfCard(entry),
          const SizedBox(height: 24),
          Text('About this book', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(_book.descriptionText),
          if (_book.subjects.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final subject in _book.subjects.take(8))
                  Chip(label: Text(subject)),
              ],
            ),
          ],
          const SizedBox(height: 12),
          _fact(Icons.event, 'First published', _book.yearLabel),
          _fact(Icons.menu_book, 'Pages', _book.pagesLabel),
          _fact(Icons.library_books, 'Editions', _book.editionsLabel),
        ],
      ),
    );
  }

  Widget _errorBanner(ApiException error) => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.errorContainer,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      children: [
        Expanded(child: Text(apiMessage(error))),
        TextButton(
          onPressed: () => unawaited(_loadWork()),
          child: const Text('Retry'),
        ),
      ],
    ),
  );

  Widget _header(ThemeData theme) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      BookCover(
        coverId: _book.coverId,
        title: _book.title,
        width: 96,
        height: 144,
      ),
      const SizedBox(width: 16),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_book.title, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(_book.authorsLabel, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            Text(
              '${_book.yearLabel} · ${_book.pagesLabel}',
              style: theme.textTheme.labelMedium,
            ),
            const SizedBox(height: 4),
            Text(_book.key, style: theme.textTheme.labelSmall),
          ],
        ),
      ),
    ],
  );

  Widget _shelfCard(ReadingEntry? entry) {
    final row = entry == null ? null : ShelfRow.join(entry, _book);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              entry == null ? 'Not on your shelf' : 'On your shelf',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            if (row == null)
              const Text('Add this book to track pages, a rating and notes.')
            else ...[
              Row(
                children: [
                  Expanded(child: Text(row.entry.status.label)),
                  Text(row.progressLabel),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(value: row.progressFraction),
              if (row.entry.rating != null) ...[
                const SizedBox(height: 8),
                Text('Your rating: ${row.entry.rating}/5'),
              ],
            ],
            const SizedBox(height: 12),
            if (entry == null)
              FilledButton.icon(
                onPressed: () => unawaited(_openForm(null)),
                icon: const Icon(Icons.add),
                label: const Text('Add to shelf'),
              )
            else
              OutlinedButton.icon(
                onPressed: () => unawaited(_openForm(entry)),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Update reading'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _fact(IconData icon, String label, String value) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon),
    title: Text(label),
    subtitle: Text(value),
  );
}
