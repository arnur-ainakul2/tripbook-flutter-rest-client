import 'package:flutter_test/flutter_test.dart';
import 'package:spine/core/api/api_exception.dart';
import 'package:spine/features/books/fake_book_repository.dart';
import 'package:spine/features/shelf/fake_shelf_repository.dart';
import 'package:spine/features/shelf/reading_entry.dart';
import 'package:spine/features/shelf/reading_status.dart';
import 'package:spine/features/shelf/shelf_model.dart';

void main() {
  test('load joins every row with its catalogue book', () async {
    final model = ShelfModel(FakeShelfRepository(), FakeBookRepository());

    await model.load();

    expect(model.rows, hasLength(4));
    final dune = model.rows.firstWhere(
      (row) => row.entry.workKey == 'OL893415W',
    );
    expect(dune.book, isNotNull);
    expect(dune.pagesLeft, 292);
    expect(dune.catalogueStale, isFalse);
    expect(model.pagesRead, 120 + 304 + 75);
    expect(model.pagesLeft, 292 + 183 + 170);
    expect(model.averageRating, 4.5);
  });

  test('the status chips filter the joined rows', () async {
    final model = ShelfModel(FakeShelfRepository(), FakeBookRepository());
    await model.load();

    expect(model.count, 4);
    expect(model.readingCount, 2);
    expect(model.finishedCount, 1);
    expect(model.wantCount, 1);

    model.setFilter(ReadingStatus.reading);
    expect(model.rows, hasLength(2));
    expect(
      model.rows.every((row) => row.entry.status == ReadingStatus.reading),
      isTrue,
    );

    model.setFilter(ReadingStatus.finished);
    expect(model.rows.single.entry.workKey, 'OL2754163W');
  });

  test('create adds the row and joins it with the catalogue', () async {
    final model = ShelfModel(FakeShelfRepository(), FakeBookRepository());
    await model.load();

    final draft = ReadingEntry.fromBook(
      FakeBookRepository.seed[5],
      status: ReadingStatus.reading,
    ).copyWith(progress: 10);
    final saved = await model.create(draft);

    expect(saved.id, isNotEmpty);
    expect(model.count, 5);
    final row = model.rows.firstWhere(
      (item) => item.entry.workKey == 'OL35610W',
    );
    expect(row.title, 'Kindred');
    expect(row.pagesLeft, 277);
  });

  test('delete removes the row from the shelf', () async {
    final model = ShelfModel(FakeShelfRepository(), FakeBookRepository());
    await model.load();

    final deleted = await model.delete('fake-1');

    expect(deleted, isTrue);
    expect(model.count, 3);
    expect(model.entryFor('OL893415W'), isNull);
  });

  test('an offline failure is an error, not an empty shelf', () async {
    final model = ShelfModel(
      FakeShelfRepository(failOnDemand: true),
      FakeBookRepository(),
    );

    await model.load();

    expect(model.error, isA<NoConnectionException>());
    expect(model.entries, isEmpty);
    expect(model.loading, isFalse);
  });
}
