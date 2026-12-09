# Decisions

One line each: what was chosen, what was rejected and why. Owner is the person
who made the call; this is a solo project, so all rows are Arnur Ainakul.

| # | Decision | Rejected alternative | Owner |
|---|---|---|---|
| 1 | Catalogue on **Open Library** (`/search.json`, `/works/{key}.json`) | Google Books — needs a key and a quota; the World Bank list — not books | Arnur |
| 2 | A **personal reading shelf**, never a library queue | "Reserve this book" — Open Library has no availability endpoint, so the app would lie | Arnur |
| 3 | Search and paging are **server-side** (`q`, `page`, `limit`) with a 400 ms debounce | Downloading the first page once and filtering it locally — fails F4 | Arnur |
| 4 | The shelf stores a **snapshot** of the catalogue fields and joins the live `Book` on top (`ShelfRow`) | Re-fetching every book inside `build()` — a request per frame, and no offline row | Arnur |
| 5 | The catalogue cache holds the **last good first page**; an empty offline catalogue rethrows instead of showing an empty list | Pretending "no results" when the network is down — dishonest offline view | Arnur |
| 6 | Shelf rows are read back **by id from a Documents list of owned ids** | Trusting `GET /objects` — it returns only the service's static samples | Arnur |
| 7 | Shelf client sends **no token** (`sendToken: false`) | Sending `Authorization` — the host answers 401 to any foreign credential | Arnur |
| 8 | The auth gate is `home: signedIn ? HomeShell : LoginScreen`, with fake auth and `wrongpass` | A router with redirects — one boolean is the whole gate, and the test is one widget test | Arnur |
| 9 | A 401 calls `onUnauthorized` **before** the exception leaves `ApiClient` | Catching 401 in every screen — one forgotten catch leaves a dead session | Arnur |
| 10 | `provider` + one `ChangeNotifier` per feature | `setState` in screens; Bloc — more ceremony than this app needs | Arnur |
| 11 | One sealed `ApiException` hierarchy with an exhaustive `apiMessage` switch | `String` error fields — the compiler stops catching missing cases | Arnur |
| 12 | JSON files in **Documents** for both caches, with `savedAt` | `Temporary` — the OS may delete it, and the stale banner needs the age | Arnur |
| 13 | `progress` is stored as **pages read**, and a percentage is derived only when the page total is known | A stored percentage — a book without a page count would divide by zero | Arnur |
| 14 | `Book` parses `description` as either a string or `{type, value}`, and drops cover ids ≤ 0 | Casting to `Map` — both shapes are real in the API, and the cast crashes | Arnur |
| 15 | Profile photo **copied into Documents** before its path is stored | Keeping the picker's cache path — evicted on the next cleanup | Arnur |
| 16 | "Open on Open Library" opens the system browser via `url_launcher` | An in-app WebView — another plugin for one link | Arnur |
| 17 | Release built with `--split-per-abi --obfuscate --split-debug-info` per version | One fat unsigned APK — no symbolication, slower install | Arnur |
| 18 | `shared_preferences_platform_interface` is a **dev** dependency, used only to install an in-memory store in widget tests | Mocking `SettingsModel` by hand — the real model then stays untested | Arnur |
| 19 | No second author, no invented partner in `TEAM.md` | A fake collaborator to satisfy the 35 % rule — dishonest and visible in `git log` | Arnur |
