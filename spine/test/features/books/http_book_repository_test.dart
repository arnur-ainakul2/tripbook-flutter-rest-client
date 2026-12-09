import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:spine/core/api/api_client.dart';
import 'package:spine/core/api/api_exception.dart';
import 'package:spine/features/books/books_cache.dart';
import 'package:spine/features/books/http_book_repository.dart';

void main() {
  late Directory cacheDir;

  setUp(() async {
    cacheDir = await Directory.systemTemp.createTemp('spine_books_test');
  });

  tearDown(() async {
    if (await cacheDir.exists()) await cacheDir.delete(recursive: true);
  });

  HttpBookRepository repoWith(MockClient client) => HttpBookRepository(
    ApiClient(client, host: 'openlibrary.test'),
    cache: BooksCache(documents: () async => cacheDir),
  );

  String searchBody({int total = 42}) => jsonEncode({
    'numFound': total,
    'start': 0,
    'docs': [
      {
        'key': '/works/OL893415W',
        'title': 'Dune',
        'author_name': ['Frank Herbert'],
        'first_publish_year': 1965,
        'cover_i': 7,
        'number_of_pages_median': 412,
        'edition_count': 180,
        'subject': ['Fiction', 'Science fiction'],
      },
    ],
  });

  test('search sends q, page and limit to /search.json', () async {
    late Uri seen;
    final repo = repoWith(
      MockClient((request) async {
        seen = request.url;
        return http.Response(searchBody(), 200);
      }),
    );

    final result = await repo.search(query: 'dune', page: 2, limit: 20);

    expect(seen.path, '/search.json');
    expect(seen.queryParameters['q'], 'dune');
    expect(seen.queryParameters['page'], '2');
    expect(seen.queryParameters['limit'], '20');
    expect(result.total, 42);
    expect(result.page, 2);
    expect(result.items.single.title, 'Dune');
    expect(result.fromCache, isFalse);
  });

  test('an empty query is normalised to the default subject', () async {
    late Uri seen;
    final repo = repoWith(
      MockClient((request) async {
        seen = request.url;
        return http.Response(searchBody(), 200);
      }),
    );

    await repo.search(query: '   ');

    expect(seen.queryParameters['q'], 'subject:fiction');
  });

  test('the first page is cached and served offline with an age', () async {
    var offline = false;
    final repo = repoWith(
      MockClient((request) async {
        if (offline) throw const SocketException('down');
        return http.Response(searchBody(), 200);
      }),
    );

    final online = await repo.search(query: 'dune');
    expect(online.fromCache, isFalse);

    offline = true;
    final cached = await repo.search(query: 'dune');

    expect(cached.fromCache, isTrue);
    expect(cached.savedAt, isNotNull);
    expect(cached.items.single.title, 'Dune');
  });

  test('a non-list docs field is a BadResponse naming books', () async {
    final repo = repoWith(
      MockClient(
        (_) async =>
            http.Response(jsonEncode({'numFound': 1, 'docs': 'nope'}), 200),
      ),
    );

    await expectLater(
      repo.search(query: 'dune'),
      throwsA(
        isA<BadResponseException>().having(
          (error) => error.message,
          'message',
          contains('books'),
        ),
      ),
    );
  });

  test('work fetches /works/{key}.json and merges the snapshot', () async {
    late Uri seen;
    final repo = repoWith(
      MockClient((request) async {
        seen = request.url;
        // The same mock answers both calls: the search that seeds the
        // snapshot and the work document that supplies the description.
        if (request.url.path == '/search.json') {
          return http.Response(searchBody(), 200);
        }
        return http.Response(
          jsonEncode({
            'title': 'Dune',
            'description': {'value': 'A desert planet.'},
            'subjects': ['Science fiction'],
          }),
          200,
        );
      }),
    );
    final base = (await repo.search(query: 'dune')).items.single;

    final work = await repo.work(base.key, base: base);

    expect(seen.path, '/works/OL893415W.json');
    expect(work.pages, 412);
    expect(work.description, 'A desert planet.');
  });
}
