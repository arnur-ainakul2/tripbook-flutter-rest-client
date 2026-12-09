import 'reading_entry.dart';

/// What the shelf file holds: the last good rows and the moment they were
/// written, so the offline banner can say how old the copy is.
class CachedShelf {
  const CachedShelf({required this.items, required this.savedAt});

  final List<ReadingEntry> items;
  final DateTime savedAt;
}
