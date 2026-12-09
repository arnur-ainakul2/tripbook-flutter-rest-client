import 'dart:async';
import 'dart:developer';

import 'package:flutter/foundation.dart';

import '../../core/api/api_exception.dart';
import 'book.dart';
import 'book_repository.dart';

/// Owns search, paging and the four states for the catalogue. No context here.
class BooksModel extends ChangeNotifier {
  BooksModel(this._repo);

  final BookRepository _repo;

  static const pageSize = 20;

  List<Book> _items = const [];
  String _query = '';
  int _page = 0;
  int _total = 0;
  bool _loading = false;
  bool _loadingMore = false;
  ApiException? _error;
  bool _fromCache = false;
  DateTime? _savedAt;
  int _generation = 0;
  bool _disposed = false;

  List<Book> get items => _items;
  String get query => _query;
  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  ApiException? get error => _error;
  bool get fromCache => _fromCache;
  DateTime? get savedAt => _savedAt;
  int get total => _total;
  int get page => _page;

  /// True while the server says there are rows the app has not fetched yet.
  bool get hasMore => !_fromCache && _page > 0 && _page * pageSize < _total;

  /// First page of a new query; the previous page is replaced, not appended.
  Future<void> search(String query) async {
    final generation = ++_generation;
    _query = query;
    _items = const [];
    _page = 0;
    _total = 0;
    _fromCache = false;
    _savedAt = null;
    _error = null;
    _loading = true;
    _loadingMore = false;
    _notify();
    try {
      final result = await _repo.search(query: query, page: 1, limit: pageSize);
      if (_disposed || generation != _generation) return;
      _items = result.items;
      _page = result.page;
      _total = result.total;
      _fromCache = result.fromCache;
      _savedAt = result.savedAt;
    } on BadResponseException catch (error) {
      log(error.message, name: 'books.badResponse');
      if (_disposed || generation != _generation) return;
      _error = error;
    } on ApiException catch (error) {
      if (_disposed || generation != _generation) return;
      _error = error;
    } finally {
      if (!_disposed && generation == _generation) {
        _loading = false;
        _notify();
      }
    }
  }

  /// Appends the next server page; concurrent taps are ignored.
  Future<void> loadMore() async {
    if (_loading || _loadingMore || !hasMore) return;
    final generation = _generation;
    final next = _page + 1;
    _loadingMore = true;
    _error = null;
    _notify();
    try {
      final result = await _repo.search(
        query: _query,
        page: next,
        limit: pageSize,
      );
      if (_disposed || generation != _generation) return;
      final known = {for (final book in _items) book.key};
      _items = [
        ..._items,
        for (final book in result.items)
          if (!known.contains(book.key)) book,
      ];
      _page = next;
      _total = result.total;
    } on BadResponseException catch (error) {
      log(error.message, name: 'books.badResponse');
      if (_disposed || generation != _generation) return;
      _error = error;
    } on ApiException catch (error) {
      if (_disposed || generation != _generation) return;
      _error = error;
    } finally {
      if (!_disposed && generation == _generation) {
        _loadingMore = false;
        _notify();
      }
    }
  }

  void retry() {
    if (_items.isEmpty) {
      unawaited(search(_query));
    } else {
      unawaited(loadMore());
    }
  }

  Future<void> refresh() => search(_query);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
