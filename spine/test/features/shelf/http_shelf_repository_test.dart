import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:spine/core/api/api_client.dart';
import 'package:spine/core/api/api_exception.dart';
import 'package:spine/features/shelf/http_shelf_repository.dart';
import 'package:spine/features/shelf/reading_entry.dart';
import 'package:spine/features/shelf/reading_status.dart';
import 'package:spine/features/shelf/shelf_cache.dart';

void main() {
  late Directory cacheDir;

  setUp(() async {
    cacheDir = await Directory.systemTemp.createTemp('spine_shelf_test');
  });

  tearDown(() async {
    if (await cacheDir.exists()) await cacheDir.delete(recursive: true);
  });

  Map<String, dynamic> row(
    String id,
    String title, {
    int progress = 0,
    String kind = 'reading',
    DateTime? addedAt,
  }) => {
    'id': id,
    'name': 'reading: $title',
    'data': {
      'kind': kind,
      'workKey': 'OL${id}W',
      'title': title,
      'authors': ['An author'],
      'status': 'reading',
      'progress': progress,
      'rating': 4,
      'notes': '',
      'startedAt': null,
      'finishedAt': null,
      'addedAt': (addedAt ?? DateTime(2026, 1, 1)).toIso8601String(),
    },
  };

  HttpShelfRepository repoWith(MockClient client, ShelfCache cache) =>
      HttpShelfRepository(
        ApiClient(client, host: 'restful.test'),
        cache: cache,
      );

  test('getAll keeps reading rows only and sorts newest first', () async {
    final cache = ShelfCache(documents: () async => cacheDir);
    final repo = repoWith(
      MockClient(
        (_) async => http.Response(
          jsonEncode([
            row('1', 'Older', addedAt: DateTime(2026, 1, 1)),
            row('2', 'Newer', addedAt: DateTime(2026, 1, 2)),
            row('3', 'Foreign', kind: 'trip'),
          ]),
          200,
        ),
      ),
      cache,
    );

    final snapshot = await repo.getAll();

    expect(snapshot.fromCache, isFalse);
    expect(snapshot.items, hasLength(2));
    expect(snapshot.items.first.title, 'Newer');
    expect(snapshot.items.last.title, 'Older');
  });

  test('create posts the reading wrapper and caches the new id', () async {
    final cache = ShelfCache(documents: () async => cacheDir);
    late Map<String, dynamic> body;
    final repo = repoWith(
      MockClient((request) async {
        body = jsonDecode(request.body) as Map<String, dynamic>;
        final data = body['data'] as Map<String, dynamic>;
        return http.Response(
          jsonEncode({'id': 'new-1', 'name': body['name'], 'data': data}),
          201,
        );
      }),
      cache,
    );

    final saved = await repo.create(_draft('Dune', progress: 10));

    expect(saved.id, 'new-1');
    expect(body['name'], 'reading: Dune');
    expect((body['data'] as Map<String, dynamic>)['kind'], 'reading');
    final cached = await cache.load();
    expect(cached?.items.single.id, 'new-1');
  });

  test('delete removes the cached row', () async {
    final cache = ShelfCache(documents: () async => cacheDir);
    var deletes = 0;
    final repo = repoWith(
      MockClient((request) async {
        if (request.method == 'DELETE') {
          deletes++;
          return http.Response('', 204);
        }
        return http.Response('', 200);
      }),
      cache,
    );
    await cache.save([_draft('Dune', progress: 10).copyWith(id: 'row-9')]);

    await repo.delete('row-9');

    expect(deletes, 1);
    final cached = await cache.load();
    expect(cached?.items, isEmpty);
  });

  test('offline getAll returns the saved rows with their age', () async {
    var offline = false;
    final cache = ShelfCache(documents: () async => cacheDir);
    final repo = repoWith(
      MockClient((_) async {
        if (offline) throw const SocketException('down');
        return http.Response(
          jsonEncode([row('1', 'Dune', progress: 120)]),
          200,
        );
      }),
      cache,
    );

    await repo.getAll();
    offline = true;
    final snapshot = await repo.getAll();

    expect(snapshot.fromCache, isTrue);
    expect(snapshot.savedAt, isNotNull);
    expect(snapshot.items.single.title, 'Dune');
  });

  test('a data object with the wrong type is a BadResponse', () async {
    final repo = repoWith(
      MockClient(
        (_) async => http.Response(
          jsonEncode([
            {
              'id': '1',
              'data': {
                'kind': 'reading',
                'title': 'Broken',
                'progress': 'many',
              },
            },
          ]),
          200,
        ),
      ),
      ShelfCache(documents: () async => cacheDir),
    );

    await expectLater(repo.getAll(), throwsA(isA<BadResponseException>()));
  });
}

// A shelf row shaped like a catalogue snapshot; tests only need a few fields.
ReadingEntry _draft(String title, {int progress = 0}) => ReadingEntry(
  id: '',
  workKey: 'OL893415W',
  title: title,
  authors: const ['Frank Herbert'],
  totalPages: 412,
  status: ReadingStatus.reading,
  progress: progress,
  notes: '',
  addedAt: DateTime(2026, 1, 1),
);
