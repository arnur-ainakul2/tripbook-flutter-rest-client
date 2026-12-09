# Spine â€” reading shelf

A Flutter REST API client for readers: a **catalogue** of books from Open
Library with server-side search and paging, and a **personal shelf** with full
create / read / update / delete on a hosted CRUD service. Eight screens, one
`MaterialApp`, four states on every list, storage that survives a restart, 62
offline tests in about four seconds, and a signed release.

## What it does

- **Explore** â€” books from `openlibrary.org`: search is sent to the server
  after a 400 ms debounce, paging is the server's (`page`, `limit`, 20 per
  page), a Load-more button and a scroll threshold fetch the next page, a 600 px
  grid appears on tablets, and the last good first page opens offline with a
  "saved 2 h ago" banner (F4).
- **Book detail** â€” the search snapshot renders immediately, the work document
  arrives and replaces the description and subjects; covers fall back to a
  placeholder, and "Open on Open Library" hands the work to the system browser
  through `url_launcher`.
- **My shelf** â€” the reader's own rows on `api.restful-api.dev`; create, edit,
  delete with a confirmation, status chips with live counts, pages read / left,
  a 600 px grid, four states and an offline copy with its age.
- **The join (F5)** â€” every shelf row is a `ReadingEntry` joined with the fresh
  catalogue `Book`; `ShelfRow` derives pages left and progress in the model, not
  in `build()`.
- **Entry form** â€” status, pages read, rating and notes; a cross-field validator
  rejects progress above the page count and a "finished" book that is not read
  to the last page; `PopScope` asks before discarding a dirty form.
- **Reading stats** â€” count, pages read, pages left, average rating and a bar
  per status, all model getters with tests.
- **Auth gate (F3)** â€” fake sign-in, token in secure storage; a 401 signs the
  user out and the gate rebuilds to Login.
- **Settings / About** â€” dark mode, a profile photo behind the runtime
  permission flow (copied into Documents), version, build mode, environment,
  both hosts, `applicationId` and licences.

## Screens

| # | Screen | Route |
|---|---|---|
| 1 | Login | gate home |
| 2 | Explore | tab 0 |
| 3 | Book detail | `/book` |
| 4 | My shelf | tab 1 |
| 5 | Entry form | `/entry-form` |
| 6 | Reading stats | `/shelf-stats` |
| 7 | Settings | tab 2 |
| 8 | About | `/about` |

## Screenshots

Captured from the signed release build on a Pixel 7 (Android 36) with the real
APIs: `docs/screenshots/`.

| File | Screen | Shows |
|---|---|---|
| `01-login.png` | Login | the gate, the "wrongpass" hint |
| `02-explore.png` | Explore | the first page from Open Library with covers |
| `02-explore-search.png` | Explore | the server search for "dune" (48 460 hits) |
| `03-book-detail.png` | Book detail | the work document's description, the shelf card |
| `04-entry-form.png` | Entry form | status, 210 of 605 pages, 4 stars |
| `05-shelf.png` | My shelf | the joined rows and the counts |
| `06-stats.png` | Reading stats | totals, average rating, a bar per status |
| `07-settings.png` | Settings | dark mode, the profile photo, About, sign out |
| `07-settings-dark.png` | Settings | dark mode switched on |
| `08-about.png` | About | version, mode, environment, both hosts |
| `09-explore-cached.png` | Explore | the saved first page with the stale banner |
| `10-login-401.png` | Login | the 401 error message after `wrongpass` |

The recording of the defence walkthrough lives next to them once it is cut
(an owner task).

## Run it

```bash
cd spine
flutter pub get

# Offline demo and the defence: no network at all.
flutter run --dart-define=USE_FAKES=true

# Real APIs with the production environment file.
flutter run --dart-define-from-file=env/prod.json

# A different host without editing a file:
flutter run --dart-define=BOOKS_HOST=openlibrary.org
```

Sign in with any valid email and an 8+ character password; type `wrongpass` as
the password to see the 401 path.

Quality gates:

```bash
flutter analyze
dart format --output=none --set-exit-if-changed .
flutter test
bash tool/check_layers.sh      # prints nothing, exits 0
```

## Architecture (five lines)

1. `lib/core/api/` â€” `ApiClient` owns the wire: `Uri.https`, a 10-second
   timeout, an honest `User-Agent`, `Authorization: Bearer` only when the host
   accepts it, `onUnauthorized` before a 401 leaves the client, debug logging
   of method/path/status/time, and the status-to-exception mapping.
2. `lib/core/ui/` â€” one shared `LoadingView` / `ErrorView` / `EmptyView` /
   `StaleBanner`, and one exhaustive `apiMessage` switch over the sealed
   `ApiException` hierarchy.
3. Models are immutable with `fromJson` / `toJson` / `copyWith`; the API's
   nullable fields and union shapes (`description`, cover ids, dates) are
   normalised at the edge, and derived values (`pagesLeft`,
   `progressFraction`, `authorsLabel`) live in the model.
4. One repository interface per resource with an `Httpâ€¦` and a `Fakeâ€¦`
   implementation; the fakes are deterministic, page like the server and can
   fail on demand.
5. One `ChangeNotifier` per feature owns loading / error / items and never sees
   `BuildContext`; `main.dart` is the only composition root and the only place
   that picks real or fake.

```
lib/
  core/            env.dart, api/, storage/, ui/
  features/        auth/ books/ shelf/ settings/ shell/
  app.dart         MaterialApp, routes, theme, the auth gate
  main.dart        composition root (USE_FAKES)
test/              mirrors lib/, plus support/
tool/              check_layers.sh, planted_crash.dart, branding.ps1
```

## Data, storage and the wire

| What | Where |
|---|---|
| Catalogue | `https://openlibrary.org` â€” `/search.json?q=â€¦&page=N&limit=20&fields=â€¦`, `/works/{key}.json` |
| Shelf | `https://api.restful-api.dev/objects` â€” GET / POST / PUT / DELETE |
| Catalogue cache | `getApplicationDocumentsDirectory()/spine_books.json`, with `savedAt` |
| Owned shelf ids | `getApplicationDocumentsDirectory()/spine_shelf.json`, the cache to reconcile |
| Token | `flutter_secure_storage` only |
| Settings | `shared_preferences`, read before `runApp` |
| Profile photo | copied from the picker cache into Documents by `PhotoStore` |

The endpoints, the two document shapes and a live check are documented in
[`docs/api.md`](docs/api.md).

`api.restful-api.dev` answers **401 to any** `Authorization` header that it did
not issue â€” including the token from this app's fake sign-in. The shelf client
therefore opts out with `sendToken: false`; the Open Library client does the
same and identifies itself with a `User-Agent` instead. The token still lives
only in `flutter_secure_storage`, the 401 â†’ sign-out path is unit-tested, and
`wrongpass` demonstrates it in the UI.

The same host's public `GET /objects` returns only its fixed sample rows;
objects created with `POST /objects` are readable at `GET /objects/{id}` but do
not join that list. Spine therefore keeps the ids it owns in
`spine_shelf.json` (Documents) and reconciles each one on load: a row deleted
elsewhere disappears, an unreachable one keeps its last good copy, and a
confirmed create/update/delete writes through the cache. Full CRUD is real;
discovery of rows created by *another* client is the only thing this public
service cannot offer without an account key.

## Tests

**62 tests, all green, offline, ~8 seconds.** They cover the API client's status
mapping, timeout, User-Agent and 401 callback; both models' `fromJson` (missing
fields, union description, negative cover id, round-trip); the join's derived
pages and clamping; the HTTP repositories against `MockClient` (search
parameters, caching, work merge, envelope filtering, wrong type, CRUD
statuses); both `ChangeNotifier`s (data, paging, filters, no connection,
disposal); the form validators; and the four-state widget tests for both lists,
the 600 px grids and the auth gate.

```
$ flutter test
00:08 +62: All tests passed!
```

## Quality gates

```
$ flutter analyze
Analyzing spine...
No issues found! (ran in 2.9s)

$ dart format --output=none --set-exit-if-changed .
Formatted 65 files (0 changed) in 0.55 seconds.

$ bash tool/check_layers.sh
(no output, exit 0)
```

## Team

| Name | Owns | GitHub |
|---|---|---|
| Arnur Ainakul | books + shelf + auth, core, release | @arnur-ainakul2 |

Solo submission, approved by the instructor; `TEAM.md` records the owner table,
the workflow, `git shortlog -sn` and the backend URLs. No partner is invented.

## Decisions

1. Open Library for the catalogue: no key, a real server-side search endpoint,
   and work documents with descriptions. Google Books needs a key and a quota.
   *Arnur.*
2. A personal shelf, not a library reservation: Open Library cannot report
   availability, so the app never promises a copy. *Arnur.*
3. Search and paging stay on the server (`q`, `page`, `limit`) with a 400 ms
   debounce; nothing filters a whole downloaded catalogue. *Arnur.*
4. The shelf stores a catalogue snapshot and joins the live book on top, so a
   row renders offline and a fresh catalogue still wins when it answers.
   *Arnur.*
5. Progress is stored as pages read, and the percentage is derived only when
   the total is known; a book without a page count cannot divide by zero.
   *Arnur.*
6. `Httpâ€¦` and `Fakeâ€¦` behind an interface, chosen only in `main.dart`, so
   `USE_FAKES=true` swaps the wire layer without touching a screen. *Arnur.*
7. Fake sign-in with `wrongpass`: the defence machine has no network, and one
   magic password proves the 401 path. *Arnur.*
8. A sealed `ApiException` with one exhaustive `apiMessage` switch, so a new
   subclass breaks the build until every screen has a message. *Arnur.*
9. JSON files in Documents as the offline caches instead of a database: two
   resources, two files, and the timestamp travels with the items. *Arnur.*
10. Obfuscated `--split-per-abi` releases with symbols archived per version, so
    the arm64 APK stays small and a phone trace can be symbolicated. *Arnur.*

The full table, including rejected alternatives, is in
[`docs/decisions.md`](docs/decisions.md).

## Pre-release checklist (14 boxes)

| # | Check | Proof |
|---|---|---|
| 1 | `flutter analyze` is 0 issues | output above |
| 2 | `dart format .` has no diff | output above |
| 3 | Tests are green, offline, under 10 s | 62 tests, ~8 s |
| 4 | `USE_FAKES=true` runs the whole app with no network | fakes cover search, paging, the join, CRUD and the 401 path |
| 5 | Postman/live screenshots of both APIs are in `docs/` | `docs/screenshots/02-explore.png`, `05-shelf.png`, `09-explore-cached.png`; live status codes in `docs/api.md` |
| 6 | Version bumped at least once | `1.0.0+1` now; `1.1.0+` at the exam session |
| 7 | Release signed with the upload key | `docs/signing.txt` (`apksigner --print-certs`) |
| 8 | `--release --split-per-abi --obfuscate --split-debug-info` | `releases/v1.0.0` |
| 9 | Symbols archived per version | `releases/v1.0.0/symbols` |
| 10 | Installed from the file on a real phone over mobile data | **owner task** â€” arm64 APK attached to the release |
| 11 | Two GitHub Releases with the arm64 APK | `v1.0.0` now, `v1.1.0+` at the exam session |
| 12 | Icon, splash, app name, INTERNET, only used permissions | `assets/branding/`, `android/app/src/main/AndroidManifest.xml`, `ios/Runner/Info.plist` |
| 13 | About shows version, mode, `Env.name` and hosts | release build, `docs/screenshots/08-about.png` |
| 14 | README / PROPOSAL / TEAM / CHANGELOG / docs complete | this file, `PROPOSAL.md`, `TEAM.md`, `CHANGELOG.md`, `docs/` |

## Where the requirements live

| Requirement | Files |
|---|---|
| Features: model, repository, `ChangeNotifier`, screens, tests | `lib/features/books/`, `lib/features/shelf/`, `lib/features/auth/`, `test/features/` |
| Seven or more screens | Login, Explore, Book detail, My shelf, Entry form, Reading stats, Settings, About |
| F3 â€” 401 returns to login | `lib/app.dart`, `lib/core/api/api_client.dart`, `test/features/auth/auth_gate_test.dart` |
| F4 â€” server-side search/paging | `lib/features/books/http_book_repository.dart`, `books_model.dart`, `books_screen.dart` |
| F5 â€” cross-resource join with a test | `lib/features/shelf/shelf_row.dart`, `test/features/shelf/shelf_row_test.dart` |
| F13 â€” no `print`, no bare `!`, no empty catch, `build()` under 60 lines | `analysis_options.yaml`, `tool/check_layers.sh`, `lib/` |
| 600 px `LayoutBuilder` on two screens | `lib/features/books/books_screen.dart`, `lib/features/shelf/shelf_screen.dart` |
| Four states + honest offline views | `lib/core/ui/`, both `*_screen.dart`, `docs/decisions.md` rows 5 and 12 |
| Specific `ApiException` messages | `lib/core/api/api_exception.dart`, `lib/core/ui/api_message.dart` |
| `USE_FAKES=true` | `lib/main.dart`, `fake_book_repository.dart`, `fake_shelf_repository.dart` |
| 15+ tests under 15 s | 62 tests, ~8 s |
| Layer script | `tool/check_layers.sh` |
| Two releases, signed APK, symbols | `releases/`, `docs/signing.txt`, `CHANGELOG.md` |

