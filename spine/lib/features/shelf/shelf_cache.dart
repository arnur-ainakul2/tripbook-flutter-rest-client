import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'cached_shelf.dart';
import 'reading_entry.dart';

/// The rows this device created, kept in Documents.
///
/// The public CRUD service lists only its own sample rows and exposes a
/// created row by id. This cache remembers the rows Spine owns so the shelf
/// survives a restart and can be reconciled one id at a time; it is not a
/// source of truth and never hides a failed delete.
class ShelfCache {
  ShelfCache({Future<Directory> Function()? documents})
    : _documents = documents ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _documents;

  Future<File> _file() async {
    final dir = await _documents();
    return File('${dir.path}/spine_shelf.json');
  }

  Future<void> save(List<ReadingEntry> items) async {
    final file = await _file();
    await file.writeAsString(
      jsonEncode({
        'savedAt': DateTime.now().toIso8601String(),
        'items': [
          for (final entry in items) {...entry.toJson(), 'id': entry.id},
        ],
      }),
    );
  }

  /// null when there is no readable file; the caller decides what to show.
  Future<CachedShelf?> load() async {
    final file = await _file();
    if (!await file.exists()) return null;
    try {
      final raw = jsonDecode(await file.readAsString());
      if (raw is! Map<String, dynamic>) return null;
      final items = raw['items'];
      final savedAt = DateTime.tryParse(raw['savedAt'] as String? ?? '');
      if (items is! List || savedAt == null) return null;
      return CachedShelf(
        items: [
          for (final item in items)
            if (item is Map<String, dynamic>) ReadingEntry.fromJson(item),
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
