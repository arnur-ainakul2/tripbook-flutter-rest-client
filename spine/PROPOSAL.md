# Spine — proposal

> Final project, Mobile Development 2026. Solo submission: the pair was not
> formed and the instructor approved working alone (recorded in `TEAM.md`).
> Scope changes after approval are written into this file.

## 1. The user and the sentence

A student who reads for pleasure and keeps losing track of what is in progress.
In one sentence: **a reader finds a book in Open Library, puts it on a personal
shelf, and tracks pages read, status and a rating.**

The catalogue is where the reader decides *what* to read next; the shelf is
where the decision becomes a private list with progress; the stats screen is
what turns the list into "am I actually reading more this month".

## 2. Features

| Folder | What it does | Owner |
|---|---|---|
| `lib/features/books/` | Open Library catalogue: debounced server search, server-side paging, a work detail fetched separately, covers with a placeholder, an offline first page with a stale banner, a 600 px grid | Arnur Ainakul |
| `lib/features/shelf/` | The reader's own rows on a hosted CRUD service: full create / read / update / delete, status chips, a cross-resource join with the catalogue, stats, an offline copy | Arnur Ainakul |
| `lib/features/auth/` | Sign-in gate: fake auth, token in secure storage, a 401 signs the user out and returns to login | Arnur Ainakul |
| `lib/features/settings/` | Shared shell: dark mode, profile photo permission flow, About | Arnur Ainakul |
| `lib/features/shell/` | Shared shell: bottom navigation, reading badge | Arnur Ainakul |

Three graded features (`books`, `shelf`, `auth`); `settings` and `shell` are
shared shell, not features.

## 3. Screens

| # | Screen | Shows | States |
|---|---|---|---|
| 1 | Login | email + password form, sign in | idle, in flight (button disabled), error (401 message) |
| 2 | Explore | paged book list/grid, debounced search, quick subject chips | loading, error + Retry, empty + suggestion, data, stale banner |
| 3 | Book detail | cover, title, authors, description, subjects, facts, shelf card, "Open on Open Library" | work loading bar, work error + Retry, snapshot data |
| 4 | My shelf | joined rows, status chips with counts, pages summary, menu edit/delete with confirmation | loading, error + Retry, empty + action, filtered-empty, data, offline banner |
| 5 | Entry form | create/edit: status, pages read, rating, notes | validators (cross-field), dirty-form discard prompt, save in flight, error |
| 6 | Reading stats | count, pages read, pages left, average rating, a bar per status | loading, error, empty + back, data |
| 7 | Settings | dark mode, profile photo, About, sign out | idle, photo permission denied / blocked |
| 8 | About | version, build mode, environment, both hosts, applicationId, licences | data |

The first launch goes login → Explore → (empty shelf with a "Find a book"
action).

## 4. Data

**Catalogue — Open Library**, `https://openlibrary.org`, no API key:

- `GET /search.json?q=…&page=N&limit=20&fields=…` — search and paging are the
  server's, not the device's (F4). An empty query becomes `subject:fiction`.
- `GET /works/{key}.json` — the description and the longer subject list that
  the search document omits.

`Book`: `key`, `title`, `authors`, `firstPublishYear`, `coverId`, `pages`,
`editionCount`, `subjects`, `description`. Open Library omits most of them and
spells `description` either as a string or as `{type, value}`; both shapes are
parsed at the edge, and a cover id of `-1` is treated as missing.

**Collection — restful-api.dev**, `https://api.restful-api.dev/objects`, full
CRUD, no key. Each row is `{id, name, data}` and the app writes
`data.kind = "reading"`.

`ReadingEntry`: `id`, `workKey`, `title`, `authors`, `coverId`, `totalPages`,
`status` (want / reading / finished), `progress` (pages, never a percentage),
`rating`, `notes`, `startedAt`, `finishedAt`, `addedAt`. The catalogue fields
are stored as a snapshot so the shelf renders offline.

**Join (F5)**: `ShelfRow` combines a `ReadingEntry` with the fresh catalogue
`Book` for the same `workKey` and derives `title`, `authors`, `coverId`,
`totalPages`, `pagesRead`, `pagesLeft` and `progressFraction`. The rule lives in
`shelf_row.dart` with `test/features/shelf/shelf_row_test.dart` and is also
exercised by `shelf_model_test.dart`; no tile fetches a book inside `build()`.

## 5. Storage and the device features

| What | Where |
|---|---|
| Session token | `flutter_secure_storage` only |
| Theme, avatar path | `shared_preferences`, read before `runApp` |
| Last good catalogue first page + `savedAt` | `Documents/spine_books.json` |
| Owned shelf rows + `savedAt` | `Documents/spine_shelf.json` |
| Profile photo | copied from the picker cache into Documents by `PhotoStore` |

Device features: the profile photo comes from `image_picker` behind a runtime
`permission_handler` permission (a permanently denied state opens the system
settings); the detail screen hands a work to the browser through
`url_launcher`. Both are real platform channels, not mocks.

## 6. Split

| Area | Owner | Reviewer |
|---|---|---|
| `features/books/`, `core/api/`, `core/env.dart` | Arnur Ainakul | instructor (proposal review) |
| `features/shelf/`, `core/storage/` | Arnur Ainakul | instructor (proposal review) |
| `features/auth/`, `features/settings/`, `features/shell/`, `lib/core/ui/` | Arnur Ainakul | instructor (proposal review) |
| Release, keystore, symbols, README | Arnur Ainakul | — |

Demo at the defence: server search + paging (books), the join and CRUD (shelf),
the 401 path (auth), the photo permission flow (settings).

## 7. Risks

1. **Open Library cannot report availability.** It is a bibliographic database,
   not a lending queue: there is no "available copies" endpoint. Mitigation:
   the product is a *personal shelf* — it tracks what the reader owns or wants,
   with pages and a rating. It never promises a copy in a library.
2. **The CRUD service's public list is static.** `GET /objects` returns only
   the service's own samples; a created row is readable at `GET /objects/{id}`
   but never joins that list. Mitigation: the app keeps the ids it created in
   `spine_shelf.json` and reconciles each one by id, so create, read, update
   and delete are real and survive a restart.
3. **Open Library is a public service with unknown rate limits.** Mitigation: a
   10-second timeout, `429` mapped to "Too many requests", a 400 ms search
   debounce, one work request per visible row (not per frame), and an offline
   cache for both resources.
4. **Solo timing.** Three features and eight screens. The base is the Lab 2
   code, verified at 62 green tests, so the new work is the book/shelf
   rename, server search, the join, the stats screen, the auth gate and the
   release paperwork.

## 8. Milestones

- **week 15** — `v1.0.0`: signed APK, `USE_FAKES=true` and the real APIs, at
  least five screens, at least fifteen tests.
- **exam session** — `v1.1.0+`: the full scope above, `CHANGELOG.md`,
  `docs/decisions.md`, the fourteen boxes, screenshots, the recording, the
  real-phone install and the final `TEAM.md`.
