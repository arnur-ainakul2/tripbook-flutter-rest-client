import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:spine/core/storage/photo_store.dart';

void main() {
  late Directory documents;
  late Directory cache;

  setUp(() async {
    documents = await Directory.systemTemp.createTemp('spine_docs');
    cache = await Directory.systemTemp.createTemp('spine_cache');
  });

  tearDown(() async {
    for (final directory in [documents, cache]) {
      if (await directory.exists()) await directory.delete(recursive: true);
    }
  });

  test(
    'the picked photo is copied into Documents, not left in cache',
    () async {
      final source = File('${cache.path}/picked.png');
      await source.writeAsBytes([1, 2, 3, 4]);

      final store = PhotoStore(documents: () async => documents);
      final saved = await store.persist(source.path);

      expect(saved, endsWith('profile_photo.png'));
      expect(saved.startsWith(documents.path), isTrue);
      expect(saved.startsWith(cache.path), isFalse);
      expect(await File(saved).readAsBytes(), [1, 2, 3, 4]);
    },
  );

  test('a second photo overwrites the first', () async {
    final store = PhotoStore(documents: () async => documents);
    final first = File('${cache.path}/first.jpg')..writeAsBytesSync([1]);
    final second = File('${cache.path}/second.jpg')..writeAsBytesSync([2, 2]);

    final firstPath = await store.persist(first.path);
    final secondPath = await store.persist(second.path);

    expect(secondPath, firstPath);
    expect(await File(secondPath).readAsBytes(), [2, 2]);
  });
}
