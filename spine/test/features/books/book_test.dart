import 'package:flutter_test/flutter_test.dart';
import 'package:spine/features/books/book.dart';

void main() {
  test('a search document with missing fields still parses', () {
    final book = Book.fromSearchJson({
      'key': '/works/OL893415W',
      'title': 'Dune',
      'author_name': 'not a list',
    });

    expect(book.key, 'OL893415W');
    expect(book.title, 'Dune');
    expect(book.authors, isEmpty);
    expect(book.pages, isNull);
    expect(book.coverId, isNull);
    expect(book.isValid, isTrue);
  });

  test('a cover id of -1 is treated as missing', () {
    final book = Book.fromSearchJson({
      'key': '/works/OL1W',
      'title': 'No cover',
      'cover_i': -1,
    });

    expect(book.coverId, isNull);
    expect(book.coverUrl, isNull);
  });

  test('a cover id becomes the covers.openlibrary.org URL', () {
    final book = Book.fromSearchJson({
      'key': '/works/OL1W',
      'title': 'Covered',
      'cover_i': 240727,
    });

    expect(book.coverUrl, 'https://covers.openlibrary.org/b/id/240727-M.jpg');
  });

  test('a work description is a string or a value object', () {
    final asString = Book.fromWorkJson('OL1W', {
      'title': 'One',
      'description': 'A plain string.',
    });
    final asObject = Book.fromWorkJson('OL2W', {
      'title': 'Two',
      'description': {'type': '/type/text', 'value': 'A value object.'},
    });

    expect(asString.description, 'A plain string.');
    expect(asObject.description, 'A value object.');
  });

  test('a work document keeps the search page count and adds subjects', () {
    final base = Book.fromSearchJson({
      'key': '/works/OL893415W',
      'title': 'Dune',
      'author_name': ['Frank Herbert'],
      'cover_i': 7,
      'number_of_pages_median': 412,
      'subject': ['Fiction'],
    });
    final work = Book.fromWorkJson('OL893415W', {
      'title': 'Dune',
      'description': 'A desert planet.',
      'subjects': ['Science fiction', 'Desert planets'],
      'covers': [99],
    }, base: base);

    expect(work.pages, 412);
    expect(work.coverId, 7);
    expect(work.authors, ['Frank Herbert']);
    expect(work.subjects, ['Science fiction', 'Desert planets']);
    expect(work.description, 'A desert planet.');
  });
}
