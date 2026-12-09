import 'book.dart';

/// The last good first page, kept in Documents so Explore opens offline.
class CachedBooks {
  const CachedBooks({
    required this.query,
    required this.total,
    required this.items,
    required this.savedAt,
  });

  final String query;
  final int total;
  final List<Book> items;
  final DateTime savedAt;
}
