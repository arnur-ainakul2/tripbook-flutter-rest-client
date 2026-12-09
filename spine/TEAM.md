# Team — Spine (final project)

> **Solo submission.** The pair was not formed by the end of week 12. The
> instructor approved submitting alone, so every feature has one owner and one
> reviewer in the same person; the 35 % rule has no second name to compare
> against. Nothing on this page pretends a partner exists.

## 1. Owners

| Path | Owner | Reviewer |
|---|---|---|
| `lib/core/api/` | Arnur Ainakul | instructor (proposal review) |
| `lib/core/storage/` | Arnur Ainakul | instructor (proposal review) |
| `lib/core/ui/` | Arnur Ainakul | instructor (proposal review) |
| `lib/core/env.dart` | Arnur Ainakul | instructor (proposal review) |
| `lib/features/auth/` | Arnur Ainakul | instructor (proposal review) |
| `lib/features/books/` | Arnur Ainakul | instructor (proposal review) |
| `lib/features/shelf/` | Arnur Ainakul | instructor (proposal review) |
| `lib/features/settings/` | Arnur Ainakul | instructor (proposal review) |
| `lib/features/shell/` | Arnur Ainakul | instructor (proposal review) |
| `test/` | Arnur Ainakul | instructor (proposal review) |

Each graded feature is a folder under `lib/features/` with its own model,
repository, `ChangeNotifier`, screens and tests. The three graded features are
`books`, `shelf` and `auth`; `settings` and `shell` are shared.

## 2. Workflow

- `main` is the only long-lived branch. Work lands in small commits with a
  message that says what changed and why.
- `flutter analyze`, `flutter test` and `tool/check_layers.sh` run before every
  commit that touches `lib/`.
- Because there is no partner, there is no second reviewer on code. The
  compensation is mechanical: the layer script, the test count and the
  fourteen-box checklist are the review, and `docs/decisions.md` records the
  alternatives that were rejected, including the ones rejected alone.
- Scope changes go into `PROPOSAL.md`; the instructor sees them there.

## 3. Contributions

`git shortlog -sn` after the final commit:

```
    NN  Arnur Ainakul
```

One author, 100 % of the history. This is the honest state of a solo
submission, not a missing partner.

## 4. Backend

| Resource | Service | Base URL |
|---|---|---|
| Catalogue (public, read-only, server search + paging) | Open Library | `https://openlibrary.org` |
| Collection (full CRUD) | restful-api.dev | `https://api.restful-api.dev` |

Both are HTTPS and keyless, so the release needs no cleartext exception and no
local server. The app writes `data.kind = "reading"` on every row it creates so
the service's sample objects never appear on the shelf. The public
`GET /objects` list is static, so Spine keeps its own row ids in Documents and
re-reads each by id; the CRUD calls still go to the server. The service also
answers 401 to any foreign `Authorization` header, so the shelf client opts out
with `sendToken: false` while the token stays in secure storage. Endpoints and
status codes: [`docs/api.md`](docs/api.md).

## 5. Decisions

See [`docs/decisions.md`](docs/decisions.md) — one line per decision, with the
owner and the rejected alternative.
