# APIs — the two resources

Both are public HTTPS services, so the release build needs no cleartext
exception and no local server. The host names live in `lib/core/env.dart` and
are overridable with `--dart-define` / `--dart-define-from-file`
(`BOOKS_HOST`, `SHELF_HOST`, `USER_AGENT`).

## Catalogue — Open Library

`https://openlibrary.org`

| What | Request | Expected |
|---|---|---|
| Search + page | `GET /search.json?q={query}&page={n}&limit=20&fields=…` | 200, JSON object with `numFound` and `docs` |
| One work | `GET /works/{key}.json` | 200, JSON object; 404 when the key is gone |

The `fields` list is fixed (`key,title,author_name,first_publish_year,cover_i,
number_of_pages_median,edition_count,subject`): the search endpoint is much
faster when it does not serialise the full documents. Paging is the server's —
the app never downloads the whole catalogue (F4).

Search document → `Book`:

| JSON | Model | Notes |
|---|---|---|
| `key` `/works/OL893414W` | `key` `OL893414W` | the `/works/` prefix is stripped once, at the edge |
| `title` | `title` | required; a document without one is dropped |
| `author_name` | `authors` | often missing; the UI says "Unknown author" |
| `first_publish_year` | `firstPublishYear` | may be absent |
| `cover_i` | `coverId` | `-1` means "no cover" and is dropped |
| `number_of_pages_median` | `pages` | a median across editions; may be absent |
| `edition_count` | `editionCount` | |
| `subject` | `subjects` | the first ten are kept |

Work document → merges into the snapshot (`Book.mergeWork`): `title`,
`description`, `subjects` and `covers[0]`. `description` is **either** a string
**or** `{type, value}`; both shapes are real and both are parsed. The work
endpoint does not repeat authors or the page count, so the search snapshot
wins there.

Some work keys are redirects: `GET /works/OL893415W.json` answers 200 with
`{"type": {"key": "/type/redirect"}, "location": "/works/OL893414W", …}` and no
title. The app keeps the search snapshot when the work document has no title,
so a redirect degrades to "a description is missing", not an empty screen.

Covers are not part of the JSON; `Book.coverUrl` derives
`https://covers.openlibrary.org/b/id/{coverId}-M.jpg`. A missing id, a `-1` or a
404 all land on the same placeholder icon, so the layout never jumps.

### Live check, 2026-12-08

```
GET /search.json?q=dune&page=1&limit=2&fields=…  -> 200
  numFound 48450; first doc OL893414W "Dune", Frank Herbert, 1965, 155 editions
GET /works/OL893414W.json                       -> 200
  title "Dune"; description is a String; 22 subjects; no first_publish_date
GET /works/OL893415W.json                       -> 200
  type /type/redirect -> /works/OL893414W, no title (handled as above)
```

## Shelf — restful-api.dev

`https://api.restful-api.dev`

The service stores `{ id, name, data }` objects. Spine writes
`data.kind = "reading"` and ignores every row whose `kind` is different, so the
public sample objects never appear on the shelf.

| Operation | Request | Expected |
|---|---|---|
| Read all | `GET /objects` | 200, JSON array |
| Read one | `GET /objects/{id}` | 200; 404 when gone |
| Create | `POST /objects` with `{name, data}` | 200 or 201 |
| Update | `PUT /objects/{id}` with `{name, data}` | 200 |
| Delete | `DELETE /objects/{id}` | 200 or 204 |

The `data` object is the `ReadingEntry` JSON: `kind`, `workKey`, `title`,
`authors`, `coverId`, `totalPages`, `status`, `progress`, `rating`, `notes`,
`startedAt`, `finishedAt`, `addedAt`. `progress`, `coverId` and `pages` arrive
as `num` and are converted once; a wrong type becomes a `BadResponseException`
naming the shelf, never a red screen.

The public `GET /objects` is a fixed sample collection: a row created with
`POST /objects` answers at `GET /objects/{id}` but never appears in that list.
Spine stores the ids it created in `spine_shelf.json` and reconciles them on
load; the app's own shelf therefore survives a restart and a delete from
another client is detected as a 404. The authenticated service would list them
directly, but it needs an account key, which this build does not use.

### Live check, 2026-12-08

```
GET /objects                                     -> 200, JSON array of samples
```

The create → read-one → update → delete cycle is covered against `MockClient`
in `test/features/shelf/http_shelf_repository_test.dart` (the request bodies
and the 200/204 handling), and the app performs the same cycle against the live
host when `USE_FAKES` is off.

## Credentials

`api.restful-api.dev` rejects any foreign credential: an `Authorization: Bearer`
header returns **401** even on `GET /objects`, while the same request without
the header returns 200. The shelf client therefore sets `sendToken: false`
(`lib/main.dart`); the token is a local fake and this service issued none. The
Open Library client also sets `sendToken: false` and sends an honest
`User-Agent` instead (`Spine/1.0 (kz.arnur.spine)`), which is what Open Library
asks for. The 401 → sign-out path still exists in `ApiClient` and is covered by
`test/core/api/api_client_test.dart`; the fake sign-in with `wrongpass`
demonstrates it in the UI.

## Status mapping

| Status | Exception | Message on screen |
|---|---|---|
| no network / timeout | `NoConnectionException` | "No connection. Check the network and try again." |
| 401 | `UnauthorizedException` | "Your session is not valid. Sign in again." |
| 404 | `NotFoundException` | "That item is gone. Go back and refresh." |
| 429 | `RateLimitedException` | "Too many requests. Wait a moment and retry." |
| other non-2xx | `ServerException(statusCode)` | "The server answered {code}." |
| unreadable JSON | `BadResponseException` | "The server sent data the app cannot read." |
