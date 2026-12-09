import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'book.dart';
import 'cached_books.dart';

/// The last good first page lives in Documents, not Temporary.
class BooksCache {
  BooksCache({Future<Directory> Function()? documents})
    : _documents = documents ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _documents;

  Future<File> _file() async {
    final dir = await _documents();
    return File('${dir.path}/spine_books.json');
  }

  Future<void> save({
    required String query,
    required int total,
    required List<Book> items,
  }) async {
    final file = await _file();
    await file.writeAsString(
      jsonEncode({
        'query': query,
        'total': total,
        'savedAt': DateTime.now().toIso8601String(),
        'items': [for (final book in items) book.toJson()],
      }),
    );
  }

  /// null when there is no file or it was written by an older shape.
  Future<CachedBooks?> load() async {
    final file = await _file();
    if (!await file.exists()) return null;
    try {
      final raw = jsonDecode(await file.readAsString());
      if (raw is! Map<String, dynamic>) return null;
      final items = raw['items'];
      final savedAt = DateTime.tryParse(raw['savedAt'] as String? ?? '');
      if (items is! List || savedAt == null) return null;
      return CachedBooks(
        query: raw['query'] as String? ?? '',
        total: (raw['total'] as num?)?.toInt() ?? items.length,
        items: [
          for (final item in items)
            if (item is Map<String, dynamic>) Book.fromJson(item),
        ],
        savedAt: savedAt,
      );
    } on FormatException {
      return null; // unreadable cache is not worth a crash
    } on TypeError {
      return null; // an old model shape is not worth a crash
    }
  }
}
