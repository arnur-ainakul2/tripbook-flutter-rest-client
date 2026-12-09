import 'package:flutter_test/flutter_test.dart';
import 'package:spine/core/api/api_exception.dart';
import 'package:spine/features/books/book.dart';
import 'package:spine/features/books/book_repository.dart';
import 'package:spine/features/books/books_model.dart';
import 'package:spine/features/books/fake_book_repository.dart';

class _RecordingRepo implements BookRepository {
  final calls = <String>[];

  @override
  Future<BookPage> search({
    required String query,
    int page = 1,
    int limit = 20,
  }) async {
    calls.add('$query:$page');
    return (
      items: [FakeBookRepository.seed[page - 1]],
      total: 100,
      page: page,
      limit: limit,
      fromCache: false,
      savedAt: null,
    );
  }

  @override
  Future<Book> work(String key, {Book? base}) async =>
      FakeBookRepository.seed.first;
}

void main() {
  test('search asks the server for page 1 with the typed query', () async {
    final repo = _RecordingRepo();
    final model = BooksModel(repo);

    await model.search('dune');

    expect(repo.calls, ['dune:1']);
    expect(model.items, hasLength(1));
    expect(model.total, 100);
    expect(model.hasMore, isTrue);
  });

  test('load more asks for the next server page and appends it', () async {
    final repo = _RecordingRepo();
    final model = BooksModel(repo);

    await model.search('dune');
    await model.loadMore();

    expect(repo.calls, ['dune:1', 'dune:2']);
    expect(model.items, hasLength(2));
    expect(model.page, 2);
    expect(model.items.first.title, isNot(model.items.last.title));
  });

  test('a real fake catalogue pages 20 + 4 and then stops', () async {
    final model = BooksModel(FakeBookRepository());

    await model.search('');
    expect(model.items, hasLength(20));
    expect(model.hasMore, isTrue);

    await model.loadMore();
    expect(model.items, hasLength(24));
    expect(model.hasMore, isFalse);
  });

  test(
    'a failure keeps the error and empties the list; a retry recovers',
    () async {
      final repo = FakeBookRepository(failOnDemand: true);
      final model = BooksModel(repo);

      await model.search('dune');
      expect(model.error, isA<NoConnectionException>());
      expect(model.items, isEmpty);

      repo.failOnDemand = false;
      await model.search('dune');
      expect(model.error, isNull);
      expect(model.items.single.title, 'Dune');
    },
  );

  test(
    'a newer search replaces an older result instead of appending',
    () async {
      final model = BooksModel(FakeBookRepository());

      await model.search('dune');
      expect(model.items.single.title, 'Dune');

      await model.search('kindred');
      expect(model.items.single.title, 'Kindred');
      expect(model.total, 1);
    },
  );
}
