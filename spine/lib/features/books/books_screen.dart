import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/ui/app_routes.dart';
import '../../core/ui/state_views.dart';
import 'book.dart';
import 'book_args.dart';
import 'books_model.dart';
import 'widgets/book_card.dart';

/// Explore: Open Library's own search and its own pages.
///
/// Typing debounces 400 ms and sends `q` to the server; the scroll listener
/// (and the explicit button) ask for the next `page`. Nothing here filters a
/// whole downloaded list.
class BooksScreen extends StatefulWidget {
  const BooksScreen({super.key});

  @override
  State<BooksScreen> createState() => _BooksScreenState();
}

class _BooksScreenState extends State<BooksScreen> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  Timer? _debounce;

  static const _quick = <String>['fantasy', 'science fiction', 'history'];

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_maybeLoadMore);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final model = context.read<BooksModel>();
      if (model.items.isEmpty && !model.loading) {
        unawaited(model.search(''));
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _maybeLoadMore() {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    if (position.pixels >= position.maxScrollExtent - 320) {
      unawaited(context.read<BooksModel>().loadMore());
    }
  }

  void _onQueryChanged(String value) {
    setState(() {}); // the clear button follows the text
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) unawaited(context.read<BooksModel>().search(value));
    });
  }

  void _searchNow(String value, {bool fill = false}) {
    _debounce?.cancel();
    if (fill) {
      _search.text = value;
      setState(() {});
    }
    FocusScope.of(context).unfocus();
    unawaited(context.read<BooksModel>().search(value));
  }

  void _clear() {
    _search.clear();
    setState(() {});
    _searchNow('');
  }

  void _open(Book book) {
    unawaited(
      Navigator.of(context).pushNamed(Routes.book, arguments: BookArgs(book)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<BooksModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('Explore')),
      body: Column(
        children: [
          _searchField(),
          _quickChips(),
          if (model.fromCache) StaleBanner(savedAt: model.savedAt),
          Expanded(child: _body(model)),
        ],
      ),
    );
  }

  Widget _searchField() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
    child: TextField(
      controller: _search,
      textInputAction: TextInputAction.search,
      onChanged: _onQueryChanged,
      onSubmitted: _searchNow,
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      decoration: InputDecoration(
        hintText: 'Title, author or subject',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _search.text.isEmpty
            ? null
            : IconButton(
                onPressed: _clear,
                icon: const Icon(Icons.clear),
                tooltip: 'Clear search',
              ),
        border: const OutlineInputBorder(),
        isDense: true,
      ),
    ),
  );

  Widget _quickChips() => SizedBox(
    height: 44,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      children: [
        for (final query in _quick)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ActionChip(
              label: Text(_label(query)),
              onPressed: () => _searchNow(query, fill: true),
            ),
          ),
      ],
    ),
  );

  String _label(String query) =>
      query.isEmpty ? query : query[0].toUpperCase() + query.substring(1);

  Widget _body(BooksModel model) {
    if (model.loading && model.items.isEmpty) {
      return const LoadingView(label: 'Searching Open Library...');
    }
    final error = model.error;
    if (error != null && model.items.isEmpty) {
      return ErrorView(message: apiMessage(error), onRetry: model.retry);
    }
    if (model.items.isEmpty) {
      return EmptyView(
        title: model.query.trim().isEmpty ? 'Find your next book' : 'No books',
        message: model.query.trim().isEmpty
            ? 'Search Open Library by title, author or subject.'
            : 'Open Library returned nothing for "${model.query}".',
        icon: Icons.search_off,
        actionLabel: 'Popular fiction',
        onAction: () => _searchNow(''),
      );
    }
    return Column(
      children: [
        _summary(model),
        if (error != null) _inlineError(error, model),
        Expanded(child: _results(model)),
      ],
    );
  }

  Widget _summary(BooksModel model) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            '${model.items.length} of ${model.total} books',
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ),
        if (model.loadingMore)
          const SizedBox(
            height: 14,
            width: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
      ],
    ),
  );

  Widget _inlineError(ApiException error, BooksModel model) => Container(
    width: double.infinity,
    color: Theme.of(context).colorScheme.errorContainer,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Row(
      children: [
        Expanded(child: Text(apiMessage(error))),
        TextButton(onPressed: model.retry, child: const Text('Retry')),
      ],
    ),
  );

  Widget _results(BooksModel model) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= 600;
      final columns = (constraints.maxWidth / 320).floor().clamp(2, 4);
      final scale = MediaQuery.textScalerOf(context).scale(1);
      final extent = (96 + 22 * scale).clamp(112.0, 180.0).toDouble();
      return RefreshIndicator(
        onRefresh: model.refresh,
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
              sliver: wide ? _grid(model, columns, extent) : _list(model),
            ),
            SliverToBoxAdapter(child: _footer(model)),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      );
    },
  );

  Widget _grid(BooksModel model, int columns, double extent) => SliverGrid(
    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: columns,
      mainAxisExtent: extent,
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
    ),
    delegate: SliverChildBuilderDelegate((context, index) {
      final book = model.items[index];
      return BookCard(book: book, onTap: () => _open(book));
    }, childCount: model.items.length),
  );

  Widget _list(BooksModel model) => SliverList(
    delegate: SliverChildBuilderDelegate((context, index) {
      final book = model.items[index];
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: BookCard(book: book, onTap: () => _open(book)),
      );
    }, childCount: model.items.length),
  );

  Widget _footer(BooksModel model) {
    if (model.loadingMore) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (!model.hasMore) return const SizedBox(height: 8);
    final remaining = model.total - model.items.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: OutlinedButton.icon(
        onPressed: () => unawaited(model.loadMore()),
        icon: const Icon(Icons.expand_more),
        label: Text('Load more (${remaining < 0 ? 0 : remaining} left)'),
      ),
    );
  }
}
