import 'dart:async';
import 'dart:developer';

import 'package:flutter/foundation.dart';

import '../../core/api/api_exception.dart';
import '../books/book.dart';
import '../books/book_repository.dart';
import 'reading_entry.dart';
import 'reading_status.dart';
import 'shelf_repository.dart';
import 'shelf_row.dart';

/// Owns the shelf, the catalogue join and the derived counts. No context here.
class ShelfModel extends ChangeNotifier {
  ShelfModel(this._repo, this._books);

  final ShelfRepository _repo;
  final BookRepository _books;

  List<ReadingEntry> _entries = const [];
  List<ShelfRow> _rows = const [];
  Map<String, Book> _bookIndex = const {};
  bool _loading = false;
  bool _saving = false;
  bool _fromCache = false;
  DateTime? _savedAt;
  ApiException? _error;
  ReadingStatus? _filter;
  final Set<String> _deleting = <String>{};
  int _generation = 0;
  bool _disposed = false;

  List<ReadingEntry> get entries => _entries;
  bool get loading => _loading;
  bool get saving => _saving;
  bool get fromCache => _fromCache;
  DateTime? get savedAt => _savedAt;
  ApiException? get error => _error;
  ReadingStatus? get filter => _filter;
  bool isDeleting(String id) => _deleting.contains(id);

  /// The rows the screen shows: joined and then filtered by the chip row.
  List<ShelfRow> get rows {
    final filter = _filter;
    if (filter == null) return _rows;
    return [
      for (final row in _rows)
        if (row.entry.status == filter) row,
    ];
  }

  int get count => _entries.length;
  int get readingCount => countOf(ReadingStatus.reading);
  int get finishedCount => countOf(ReadingStatus.finished);
  int get wantCount => countOf(ReadingStatus.want);

  int countOf(ReadingStatus status) {
    var total = 0;
    for (final entry in _entries) {
      if (entry.status == status) total++;
    }
    return total;
  }

  /// Sums the joined pages so an unknown total never breaks the number.
  int get pagesRead {
    var total = 0;
    for (final row in _rows) {
      total += row.pagesRead;
    }
    return total;
  }

  int get pagesLeft {
    var total = 0;
    for (final row in _rows) {
      total += row.pagesLeft;
    }
    return total;
  }

  double? get averageRating {
    var sum = 0;
    var count = 0;
    for (final entry in _entries) {
      final rating = entry.rating;
      if (rating != null) {
        sum += rating;
        count++;
      }
    }
    return count == 0 ? null : sum / count;
  }

  ReadingEntry? entryFor(String workKey) {
    for (final entry in _entries) {
      if (entry.workKey == workKey) return entry;
    }
    return null;
  }

  void setFilter(ReadingStatus? value) {
    if (_filter == value) return;
    _filter = value;
    _notify();
  }

  Future<void> load() async {
    final generation = ++_generation;
    _loading = true;
    _error = null;
    _notify();
    try {
      final snapshot = await _repo.getAll();
      if (_disposed || generation != _generation) return;
      _entries = snapshot.items;
      _fromCache = snapshot.fromCache;
      _savedAt = snapshot.savedAt;
      _rows = [for (final entry in _entries) ShelfRow.fromEntry(entry)];
      _loading = false;
      _notify(); // the snapshot is readable while the join runs
      await _joinCatalogue(generation);
    } on BadResponseException catch (error) {
      log(error.message, name: 'shelf.badResponse');
      _fail(generation, error);
    } on ApiException catch (error) {
      _fail(generation, error);
    } finally {
      if (!_disposed && generation == _generation) {
        _loading = false;
        _notify();
      }
    }
  }

  void _fail(int generation, ApiException error) {
    if (_disposed || generation != _generation) return;
    _error = error;
    _entries = const [];
    _rows = const [];
    _bookIndex = const {};
  }

  /// One catalogue call per entry, concurrently; a failure keeps the snapshot.
  Future<void> _joinCatalogue(int generation) async {
    if (_entries.isEmpty) return;
    final results = await Future.wait([
      for (final entry in _entries) _fetchBook(entry.workKey),
    ]);
    if (_disposed || generation != _generation) return;
    final index = <String, Book>{};
    for (final book in results) {
      if (book != null) index[book.key] = book;
    }
    _bookIndex = index;
    _rows = [
      for (final entry in _entries) ShelfRow.join(entry, index[entry.workKey]),
    ];
    _notify();
  }

  Future<Book?> _fetchBook(String workKey) async {
    final known = _bookIndex[workKey];
    if (known != null) return known;
    try {
      return await _books.work(workKey);
    } on BadResponseException catch (error) {
      log(error.message, name: 'shelf.badResponse');
      return null;
    } on ApiException {
      return null; // the snapshot is enough to render the row
    }
  }

  Future<ReadingEntry> create(ReadingEntry draft) async {
    _saving = true;
    _notify();
    try {
      final saved = await _repo.create(draft);
      _entries = [saved, ..._entries];
      await _refreshRows();
      return saved;
    } finally {
      _saving = false;
      _notify();
    }
  }

  Future<ReadingEntry> update(ReadingEntry entry) async {
    _saving = true;
    _notify();
    try {
      final saved = await _repo.update(entry);
      _entries = [
        for (final item in _entries) item.id == saved.id ? saved : item,
      ];
      await _refreshRows();
      return saved;
    } finally {
      _saving = false;
      _notify();
    }
  }

  /// Returns true when the server confirmed the delete.
  Future<bool> delete(String id) async {
    _deleting.add(id);
    _notify();
    try {
      await _repo.delete(id);
      _entries = [
        for (final entry in _entries)
          if (entry.id != id) entry,
      ];
      _rows = [
        for (final row in _rows)
          if (row.entry.id != id) row,
      ];
      return true;
    } finally {
      _deleting.remove(id);
      _notify();
    }
  }

  Future<void> _refreshRows() async {
    final missing = {
      for (final entry in _entries)
        if (!_bookIndex.containsKey(entry.workKey)) entry.workKey,
    };
    for (final key in missing) {
      final book = await _fetchBook(key);
      if (book != null) _bookIndex = {..._bookIndex, key: book};
    }
    _rows = [
      for (final entry in _entries)
        ShelfRow.join(entry, _bookIndex[entry.workKey]),
    ];
    _notify();
  }

  void retry() => unawaited(load());

  Future<void> refresh() => load();

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
