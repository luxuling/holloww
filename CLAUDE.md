# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## State

holloww is a Mihon-style manga reader for Android and Linux with library, history and page progress synced between devices. `server/` has accounts, sync and content from the manga sources. `app/` is the Flutter app: accounts, browsing, the reader, library, history and sync work.

## Commands

Run from `server/`:

```sh
bun install
bun run db:test                # start the test Postgres on albedo and its SSH tunnel
bun test                       # all tests
bun test tests/app.test.ts     # one test file
bun run typecheck
bun run sources:check                    # test every manga source against the live sites
bun run sources:check --record kiryuu    # same for one source, and refresh its test fixture
bun run dev                    # needs server/.env, see .env.example
bun run db:migrate             # applies new files in migrations/ to DATABASE_URL
bun scripts/admin.ts           # open or close signup, block or unblock a user; prints its usage
```

Tests get their environment from `tests/setup.ts`, so they need no `.env`. Account, sync and migration tests wipe the test database on albedo; the rest run without it.

Run from `app/`. If `flutter` is not found, it is in `~/development/flutter/bin`:

```sh
flutter run -d linux                                          # or -d <phone id> from `flutter devices`
adb reverse tcp:8787 tcp:8787                                 # lets a USB phone reach `bun run dev`
flutter test
flutter test test/services/library_service_test.dart          # one test file
flutter analyze && dart format lib test
dart run build_runner build                                   # after changing lib/database/
flutter build apk --release --target-platform android-arm64
flutter build linux --release
sh packaging/linux/package.sh 0.0.0                           # after the Linux build: tar.gz with an installer
```

Run from the repository root:

```sh
bash deploy/release.test.sh    # deploy script, against a fake Podman
```

The app talks to `http://localhost:8787` unless built with `--dart-define=API_URL=https://...`.

## Architecture

```
Flutter app (SQLite, offline-first) -> Cloudflare Tunnel -> Bun API -> Neon          accounts, library, progress
             |                                                      -> source sites  search, details, chapters, page lists
             +-> source sites                                            images only
             +-> GitHub                                                  latest release version
```

- Sources are our own TypeScript adapters inside the Bun server: Komiku, Kiryuu and Shinigami. Mihon/Keiyoushi extensions are not supported.
- To add a source: write `src/sources/<id>.ts` with `defineSource`, add it to `src/sources/index.ts`, then record its fixture. The shared contract in `tests/sources/` tests it automatically. Adapters contain only what is specific to their site; rate limits, timeouts, redirects, key and result checks, and errors live in `define-source.ts` and `utils/site-client.ts`.
- The API accepts a known source ID plus keys, never a URL to fetch. Each adapter contacts only its own fixed hosts.
- In production all requests to source sites go through the Cloudflare Worker in `server/relay/`, so the sites never see the homelab's address. The server does not start without it. When a site moves, change `ALLOWED_ORIGINS` in `relay/wrangler.json` too and run `bun run relay:deploy` with the relay account's login (see the Deployment page).
- Run `bun run sources:check` after changing `site-client.ts` or a source. The fixtures do not contain the largest real responses.
- `src/routes/sources.ts` works for every registered source; adding one needs no route changes. Responses are cached in memory as JSON text.
- User data is keyed by `source_id`, `manga_key` and `chapter_key`. Keys never contain a domain, because the sites change theirs.
- Accounts use Better Auth. `src/app.ts` exposes only listed auth endpoints. Signup must finish with the emailed-code password reset, never with plain email verification, which allows account takeover.
- Signup is open or closed by a row in the `settings` table, not by an environment variable. A migration starts it closed.
- Limits: Better Auth counts per address, `services/auth.ts` per email, and `limitUser` per user. Per-email limits must treat unknown emails exactly like real ones, or they reveal who has an account.
- Log errors with `logError`, never `console.error(error)`: database and source errors contain emails, rows and what people read.
- Every table with user data needs `user_id` referencing `"user"` with `on delete cascade`; a test enforces it.
- Sync pulls use a per-user server sequence, never timestamps. `updated_at` only decides which edit wins. The sequence must be reserved inside the same transaction as the rows, or devices skip changes.
- In the app, screens read drift streams and write through `lib/services/`. Every write must mark its row `dirty` and keep `updated_at` increasing; `LibraryService` does both. A `deleted` library row stays, because history shows its title and cover.
- For a single read of the database use a `get...` method of `LibraryService`, not `.first` on a `watch...` stream, which hangs in widget tests.
- Load remote data with `Loader` or `PagedLoader` from `lib/utils/loaders.dart`. Each belongs to one query: for a new query, dispose it and create another, so late answers are dropped.
- The reader's long strip (`lib/widgets/reader/strip_view.dart`) computes every page's position from its aspect ratio. Keep it that way: Flutter's normal lists remember old positions, so zooming or late images would move the reader's place.
- What the reader shows for a page that is loading or failed fills the space it is given (`page_placeholder.dart`, `reader_page.dart`). It must never decide a page's size.
- The code field draws six boxes under one text field (`code_field.dart`). Do not split it: pasting, autofill and screen readers need one field.
- `SyncService` moves data and `SyncController` decides when. A new column in a synced table must be added to the server schema and to the JSON functions in `sync_service.dart`.
- A library row created only because a chapter was read gets `updated_at` 0, so it can never remove the manga from another device's library.
- After changing `lib/database/`, raise `schemaVersion`, add an `onUpgrade` step and test it. Devices already hold older databases.
- `SessionController` owns the signed-in state and opens one database file per user ID. The token lives only in secure storage: `flutter_secure_storage` on Android and our own `linux/runner/secret_store.cc` on Linux, because that plugin crashes the app when no keyring is available.
- The app is always dark. Colors, text styles and icons come from `lib/theme/`, named like the variables and styles in the FigCraft design; screens use the shared widgets in `lib/widgets/`, not raw Material ones or Material icons.
- Icons are Iconsax paths inside `app_icons.dart`. Their license allows them as part of code, not as separate SVG or font files, and this repository is public. The font is Figtree, whose license ships in the app.
- `CoverArt` turns a cover into ASCII art once and keeps four finished images. Use `AsciiCover` for single large spots, never in lists or grids.
- Actions without a visible button go in `ContextMenu`: long press, right click, menu key and screen reader actions at once.
- Open menus with `AppMenu`, and sheets and dialogs with `showAppSheet` or `showConfirm`. A plain `MenuAnchor` lets Android's back gesture leave the screen instead of closing the menu.
- `UpdateService` asks GitHub for the latest release once per app start and only in builds with `--dart-define=APP_VERSION=...`, which the release workflow sets. It has its own `http.Client`, because `ApiClient` sends the session token.
- Never run containers on this PC. Development and deployment containers use rootless Podman on the shared homelab host (`ssh albedo`).
- GitHub Actions tests pull requests and `main`. A `v*` tag builds the server image, a signed APK and a Linux package, and creates a **draft** release with them. Publishing that draft makes Woodpecker on albedo run `deploy/release.sh`, which restores the previous version if anything fails.
- Woodpecker's agent controls every container on albedo, so pull requests must stay turned off for this repository there. Tests belong in GitHub Actions.
- Only the release workflow has the Android signing key. Builds without it are a separate app, `dev.lxuu.holloww.dev`, so they never replace the released one or its data. Never change `applicationId` or the key: installed apps could no longer update.
- Migrations run while the old version still serves, and a rollback does not undo them. Each must also work with the previous version.
- The repository is public. Production secrets live only in Woodpecker's `env_file` secret and `/apps/holloww/.env` on albedo. Commit with the GitHub noreply address set in this repository's git config.

The pinned Zerouch knowledge pages and ADRs hold the reasoning and details.

## Zerouch

This repository is linked to Zerouch project 2c47e248-30f6-4fba-9cf8-c3d144f276e8 (hollow, key HLW). Use the zerouch MCP tools for work here.

When I ask for work (a message starting with "task", or any request to change code or docs):
1. If a matching task exists, use it. Otherwise propose a title, short description with acceptance criteria, and priority, and wait for my confirmation.
2. Call create_task in this project with assigneeId "me" and no plan, so it stays DRAFT. Write the plan with update_task, which moves it to TODO. Stop until I tell you to build.
3. Call move_task to IN_PROGRESS, then get_task_context, and follow the pinned knowledge. Do the work.
4. Finish: record durable learnings in knowledge, update_task with a "## Results" section, move_task to IN_REVIEW, and wait. Do not call move_task with DONE.
5. When I say "pr" or ask for the pull request, open it and call add_task_link with its URL, which moves the task to DONE. End the title with the task code, such as "feat(api): add sync (HLW-4)", start the body with "Zerouch: HLW-4", and put the code in the commit message. Pass tokensUsed only if you can read your usage.

Zerouch knowledge is the project's documentation. Write docs, decisions and learnings there, not in repository docs files. Call search_knowledge before writing and extend an existing page when there is one. Put new pages in decisions/ (one ADR per page), architecture/ or setup/. Only the pinned Overview and Conventions pages live at the root.

When I confirm a decision that replaces an accepted ADR or a pinned rule, create a new ADR naming the one it supersedes, leave the old text in place, and update the pinned page.

Questions that change nothing need no task.
