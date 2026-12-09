import 'reading_entry.dart';

/// The collection read plus whether it came from the offline file.
class ShelfSnapshot {
  const ShelfSnapshot({
    required this.items,
    required this.fromCache,
    this.savedAt,
  });

  final List<ReadingEntry> items;
  final bool fromCache;
  final DateTime? savedAt;
}

/// Full CRUD for the user's own shelf rows.
abstract interface class ShelfRepository {
  Future<ShelfSnapshot> getAll();
  Future<ReadingEntry> getById(String id);
  Future<ReadingEntry> create(ReadingEntry entry);
  Future<ReadingEntry> update(ReadingEntry entry);
  Future<void> delete(String id);
}
