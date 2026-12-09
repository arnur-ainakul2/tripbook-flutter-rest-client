# Changelog

Entries match GitHub Releases with the arm64 APK attached (R4, R44). The full
history of the Lab 2 base lives in `lib/lab-2/`; Spine starts at 1.0.0.

## 1.0.0 (build 1) — 2026-12-08

### Added

- **Explore** — Open Library search with a 400 ms debounce, server-side
  paging (`page`, `limit`) and a Load-more button/scroll trigger, four states,
  quick subject chips, a 600 px grid, and a cache of the last good first page
  with a stale banner (F4).
- **Book detail** — the search snapshot first, the work document fetched in the
  background and merged; cover placeholder, subjects, editions, pages, and
  "Open on Open Library" through `url_launcher`.
- **My shelf** — the reader's own rows on `api.restful-api.dev`: create, edit,
  delete with confirmation, status chips with counts, pages summary, a 600 px
  grid, an offline copy with its age, and an honest error instead of an empty
  shelf.
- **Entry form** — status, pages read, rating and notes, with a cross-field
  validator (a finished book must be read to the last page, progress cannot
  exceed the catalogue's page count), a dirty-form discard prompt and a
  disabled save button in flight.
- **Reading stats** — count, pages read, pages left, average rating and a bar
  per status, all derived as model getters.
- **The join** — `ShelfRow` combines a shelf entry with the fresh catalogue
  book and derives pages left and progress; covered by dedicated tests (F5).
- **Auth gate** — fake sign-in with `wrongpass`, token in secure storage; a 401
  calls `onUnauthorized` and the gate rebuilds to Login (F3).
- **Settings / About** — dark mode, profile photo through
  `permission_handler` + `image_picker` (copied into Documents), version, build
  mode, environment, both hosts, `applicationId` and licences.
- Fake book and shelf repositories for `--dart-define=USE_FAKES=true`.

### Internal

- The Lab 2 core (`lib/core/api`, `lib/core/ui`, `lib/core/storage`) is reused
  unchanged apart from `Env`, the User-Agent header, `onUnauthorized`, and async
  status checking.
- `Book` and `ReadingEntry` parse the real API's nullable/union shapes at the
  edge; failures become named `BadResponseException`s.
- 62 offline tests, `flutter analyze` clean, `tool/check_layers.sh` clean,
  `version: 1.0.0+1`, signed obfuscated split APK with archived symbols.
