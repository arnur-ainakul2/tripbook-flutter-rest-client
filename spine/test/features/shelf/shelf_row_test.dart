import 'package:flutter_test/flutter_test.dart';
import 'package:spine/features/books/book.dart';
import 'package:spine/features/shelf/reading_entry.dart';
import 'package:spine/features/shelf/reading_status.dart';
import 'package:spine/features/shelf/shelf_row.dart';

void main() {
  ReadingEntry entry({
    int progress = 120,
    int? totalPages = 300,
    ReadingStatus status = ReadingStatus.reading,
  }) => ReadingEntry(
    id: 'row-1',
    workKey: 'OL893415W',
    title: 'Saved snapshot',
    authors: const ['Snapshot author'],
    totalPages: totalPages,
    status: status,
    progress: progress,
    notes: '',
    addedAt: DateTime(2026, 1, 1),
  );

  const catalogueBook = Book(
    key: 'OL893415W',
    title: 'Dune',
    authors: ['Frank Herbert'],
    pages: 412,
    coverId: 7,
  );

  test('the join takes the catalogue book over the stored snapshot', () {
    final row = ShelfRow.join(entry(), catalogueBook);

    expect(row.title, 'Dune');
    expect(row.authorsLabel, 'Frank Herbert');
    expect(row.coverId, 7);
    expect(row.totalPages, 412);
    expect(row.pagesRead, 120);
    expect(row.pagesLeft, 292);
    expect(row.progressFraction, closeTo(120 / 412, 0.0001));
    expect(row.catalogueStale, isFalse);
  });

  test('a missing catalogue book falls back to the stored snapshot', () {
    final row = ShelfRow.join(entry(), null);

    expect(row.title, 'Saved snapshot');
    expect(row.totalPages, 300);
    expect(row.pagesLeft, 180);
    expect(row.catalogueStale, isTrue);
    expect(row.authorsLabel, 'Snapshot author');
  });

  test('progress clamps to the page count and an unknown total is safe', () {
    final over = ShelfRow.join(entry(progress: 999), catalogueBook);
    final unknown = ShelfRow.join(entry(progress: 40, totalPages: null), null);
    final finishedUnknown = ShelfRow.join(
      entry(progress: 0, totalPages: null, status: ReadingStatus.finished),
      null,
    );

    expect(over.pagesRead, 412);
    expect(over.pagesLeft, 0);
    expect(over.progressFraction, 1);
    expect(unknown.progressLabel, '40 pages read');
    expect(unknown.progressFraction, 0);
    expect(finishedUnknown.progressFraction, 1);
  });
}
