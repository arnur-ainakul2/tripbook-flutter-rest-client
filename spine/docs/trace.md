# A planted crash, annotated (F13 / R38)

## The defect

`ReadingEntry.fromJson` reads the progress with a cast:

```dart
progress: (json['progress'] as num?)?.toInt() ?? 0,
```

The app always writes an integer there, but a broken proxy, a mock or a changed
contract can send a string. With the repository's guard removed, the app dies
with this trace (`dart run tool/planted_crash.dart`):

```
type 'String' is not a subtype of type 'num?' in type cast
#0      new ReadingEntry.fromJson (package:spine/features/shelf/reading_entry.dart:66:33)
#1      main (file:///C:/Users/ARnur/Desktop/Flutter%20development/flutter-2026-Arnur/spine/tool/planted_crash.dart:21:16)
#2      _delayEntrypointInvocation.<anonymous closure> (dart:isolate-patch/isolate_patch.dart:313:19)
#3      _RawReceivePort._handleMessage (dart:isolate-patch/isolate_patch.dart:192:12)
```

## Reading it

| Piece | Value |
|---|---|
| Message | `type 'String' is not a subtype of type 'num?' in type cast` |
| First own frame | `new ReadingEntry.fromJson` at `lib/features/shelf/reading_entry.dart:66:33` |
| What is at 66:33 | the `as num?` cast on `json['progress']` |
| Package path | `package:spine/features/shelf/reading_entry.dart` → `lib/features/shelf/reading_entry.dart` |
| Frame #1 | `tool/planted_crash.dart`, which sends `'progress': 'a lot'` |
| Frames #2–#3 | the Dart VM entrypoint, not our code |

## What the app does instead

`HttpShelfRepository._parse` wraps `ReadingEntry.fromJson` in
`try { … } on TypeError` and rethrows
`BadResponseException('shelf row: progress, pages or rating has the wrong
type')`. The repository is the only layer allowed to translate a wire failure;
the screen then renders it through the exhaustive `apiMessage` switch, so the
user sees "The server sent data the app cannot read" and a Retry button — no red
screen and no `catch (e) {}`.

The test that keeps it honest:
`test/features/shelf/http_shelf_repository_test.dart` → "a data object with the
wrong type is a BadResponse".

## Reproduce

```
dart run tool/planted_crash.dart
```
