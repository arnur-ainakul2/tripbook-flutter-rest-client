import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import 'reading_entry.dart';
import 'shelf_cache.dart';
import 'shelf_repository.dart';

/// The shelf lives on a hosted CRUD service:
/// `https://api.restful-api.dev/objects` (named in TEAM.md).
///
/// Its objects are `{id, name, data}`; Spine writes `data.kind = 'reading'`
/// so its rows can be told apart from the service's sample objects.
///
/// The public listing is static: it returns only the service's samples, while
/// a row this app created is available at `GET /objects/{id}`. [ShelfCache]
/// remembers the ids Spine owns, and [getAll] reconciles them one by one —
/// a deleted row disappears, an unreachable one keeps its last good copy.
class HttpShelfRepository implements ShelfRepository {
  HttpShelfRepository(this._api, {this.cache});

  final ApiClient _api;
  final ShelfCache? cache;

  static const _kind = 'reading';

  @override
  Future<ShelfSnapshot> getAll() async {
    final cachedFile = await cache?.load();
    final cached = cachedFile?.items ?? const <ReadingEntry>[];
    try {
      final json = await _api.getJson(_api.uri('/objects'));
      if (json is! List) {
        throw const BadResponseException('shelf: expected a JSON array');
      }
      final byId = <String, ReadingEntry>{};
      for (final item in json) {
        if (item is! Map<String, dynamic>) continue;
        final data = item['data'];
        if (data is! Map<String, dynamic> || data['kind'] != _kind) continue;
        final entry = _parse(item);
        byId[entry.id] = entry;
      }
      await _reconcile(cached, byId);
      final items = byId.values.toList()..sort(_newestFirst);
      await cache?.save(items);
      return ShelfSnapshot(items: items, fromCache: false);
    } on NoConnectionException {
      if (cached.isNotEmpty) {
        return ShelfSnapshot(
          items: cached,
          fromCache: true,
          savedAt: cachedFile?.savedAt,
        );
      }
      rethrow; // an empty offline shelf would lie about a lost collection
    }
  }

  /// The listing cannot show created rows, so ask for each owned id.
  Future<void> _reconcile(
    List<ReadingEntry> cached,
    Map<String, ReadingEntry> byId,
  ) async {
    for (final old in cached) {
      if (byId.containsKey(old.id)) continue;
      try {
        byId[old.id] = await getById(old.id);
      } on NotFoundException {
        // Deleted elsewhere: drop it from the next save.
      } on NoConnectionException {
        byId[old.id] = old; // keep the last good copy for the offline list
      }
    }
  }

  @override
  Future<ReadingEntry> getById(String id) async {
    final json = await _api.getJson(_api.uri('/objects/$id'));
    if (json is! Map<String, dynamic>) {
      throw const BadResponseException('shelf row: expected a JSON object');
    }
    final data = json['data'];
    if (data is! Map<String, dynamic> || data['kind'] != _kind) {
      throw const NotFoundException('shelf row not found');
    }
    return _parse(json);
  }

  @override
  Future<ReadingEntry> create(ReadingEntry entry) async {
    final json = await _api.postJson(
      _api.uri('/objects'),
      _body(entry),
      expected: const {200, 201},
    );
    final saved = _parseObject(json);
    await _remember((items) => [saved, ...items]);
    return saved;
  }

  @override
  Future<ReadingEntry> update(ReadingEntry entry) async {
    final json = await _api.putJson(
      _api.uri('/objects/${entry.id}'),
      _body(entry),
      expected: const {200},
    );
    final saved = _parseObject(json);
    await _remember(
      (items) => [for (final item in items) item.id == saved.id ? saved : item],
    );
    return saved;
  }

  @override
  Future<void> delete(String id) async {
    await _api.delete(_api.uri('/objects/$id'), expected: const {200, 204});
    await _remember(
      (items) => [
        for (final item in items)
          if (item.id != id) item,
      ],
    );
  }

  /// Writes through the cache after the server confirmed the mutation.
  Future<void> _remember(
    List<ReadingEntry> Function(List<ReadingEntry>) change,
  ) async {
    final store = cache;
    if (store == null) return;
    final cached = await store.load();
    final items = change(cached?.items ?? const [])..sort(_newestFirst);
    await store.save(items);
  }

  Map<String, dynamic> _body(ReadingEntry entry) => {
    'name': 'reading: ${entry.title}',
    'data': entry.toJson(),
  };

  ReadingEntry _parseObject(dynamic json) {
    if (json is! Map<String, dynamic>) {
      throw const BadResponseException('shelf row: expected a JSON object');
    }
    return _parse(json);
  }

  ReadingEntry _parse(Map<String, dynamic> wrapper) {
    final data = wrapper['data'];
    if (data is! Map<String, dynamic>) {
      throw const BadResponseException('shelf row: data is not an object');
    }
    try {
      return ReadingEntry.fromJson({
        ...data,
        'id': wrapper['id'] as String? ?? '',
      });
    } on TypeError {
      throw const BadResponseException(
        'shelf row: progress, pages or rating has the wrong type',
      );
    } on FormatException {
      throw const BadResponseException('shelf row: a date is not ISO-8601');
    }
  }

  static int _newestFirst(ReadingEntry a, ReadingEntry b) =>
      b.addedAt.compareTo(a.addedAt);
}
