import '../books/book.dart';
import 'reading_entry.dart';
import 'reading_status.dart';

/// The join: a shelf row is the user's [ReadingEntry] plus the fresh
/// catalogue [Book] for the same work key.
///
/// Every derived value (pages left, progress) lives here, so a tile only
/// formats what the model already computed.
class ShelfRow {
  const ShelfRow({required this.entry, this.book});

  final ReadingEntry entry;
  final Book? book;

  /// True when the catalogue lookup failed and the snapshot is all we have.
  bool get catalogueStale => book == null;

  factory ShelfRow.join(ReadingEntry entry, Book? book) =>
      ShelfRow(entry: entry, book: book);

  factory ShelfRow.fromEntry(ReadingEntry entry) => ShelfRow(entry: entry);

  String get title {
    final fresh = book?.title.trim() ?? '';
    return fresh.isEmpty ? entry.title : fresh;
  }

  List<String> get authors {
    final fresh = book;
    if (fresh != null && fresh.authors.isNotEmpty) return fresh.authors;
    return entry.authors;
  }

  String get authorsLabel =>
      authors.isEmpty ? 'Unknown author' : authors.take(3).join(', ');

  int? get coverId => book?.coverId ?? entry.coverId;

  int? get totalPages => book?.pages ?? entry.totalPages;

  int get pagesRead {
    final total = totalPages;
    final value = entry.progress;
    if (value < 0) return 0;
    if (total != null && value > total) return total;
    return value;
  }

  int get pagesLeft {
    final total = totalPages;
    if (total == null) return 0;
    final left = total - pagesRead;
    return left < 0 ? 0 : left;
  }

  double get progressFraction {
    final total = totalPages;
    if (total == null || total <= 0) {
      return entry.status == ReadingStatus.finished ? 1 : 0;
    }
    final value = pagesRead / total;
    return value.clamp(0.0, 1.0);
  }

  String get progressLabel {
    final total = totalPages;
    if (total == null) return '${entry.progress} pages read';
    return '$pagesRead of $total pages · $pagesLeft left';
  }

  String get statusLabel => entry.status.label;
}
