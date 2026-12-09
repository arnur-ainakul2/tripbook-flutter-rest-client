import 'package:flutter_test/flutter_test.dart';
import 'package:spine/features/books/fake_book_repository.dart';
import 'package:spine/features/shelf/reading_entry.dart';
import 'package:spine/features/shelf/reading_status.dart';

void main() {
  ReadingEntry sample() => ReadingEntry(
    id: 'row-1',
    workKey: 'OL893415W',
    title: 'Dune',
    authors: const ['Frank Herbert'],
    coverId: 7,
    totalPages: 412,
    status: ReadingStatus.reading,
    progress: 120,
    rating: 4,
    notes: 'The spice must flow.',
    startedAt: DateTime(2026, 1, 10),
    finishedAt: null,
    addedAt: DateTime(2026, 1, 5),
  );

  test('a row round-trips through the CRUD JSON envelope', () {
    final entry = sample();
    final json = entry.toJson();
    final back = ReadingEntry.fromJson({...json, 'id': entry.id});

    expect(json['kind'], 'reading');
    expect(back.id, 'row-1');
    expect(back.workKey, 'OL893415W');
    expect(back.totalPages, 412);
    expect(back.status, ReadingStatus.reading);
    expect(back.progress, 120);
    expect(back.rating, 4);
    expect(back.startedAt, DateTime(2026, 1, 10));
    expect(back.finishedAt, isNull);
    expect(back.addedAt, DateTime(2026, 1, 5));
  });

  test('fromBook copies the catalogue snapshot into the row', () {
    final book = FakeBookRepository.seed.first;
    final entry = ReadingEntry.fromBook(book);

    expect(entry.workKey, book.key);
    expect(entry.title, 'Dune');
    expect(entry.authors, ['Frank Herbert']);
    expect(entry.totalPages, 412);
    expect(entry.coverId, book.coverId);
    expect(entry.status, ReadingStatus.want);
    expect(entry.progress, 0);
  });

  test('an unknown status string becomes want to read', () {
    expect(ReadingStatus.fromJson('dropped'), ReadingStatus.want);
    expect(ReadingStatus.fromJson(null), ReadingStatus.want);
  });

  test('a row read from JSON defaults progress and rating safely', () {
    final entry = ReadingEntry.fromJson({
      'workKey': 'OL1W',
      'title': 'Bare row',
      'addedAt': '2026-01-01T00:00:00.000',
    });

    expect(entry.id, isEmpty);
    expect(entry.status, ReadingStatus.want);
    expect(entry.progress, 0);
    expect(entry.rating, isNull);
    expect(entry.authors, isEmpty);
  });
}
