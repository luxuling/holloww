# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## State

holloww is a Mihon-style manga reader for Android and Linux with library, history and page progress synced between devices. `server/` runs on Bun, but its auth and `/sync` code are still prototypes that HLW-3 and HLW-4 replace. `app/` is the Flutter app: navigation and the local database work, but it does not talk to the server yet.

## Commands

Run from `server/`:

```sh
bun install
bun test                       # all tests
bun test tests/auth.test.ts    # one test file
bun run typecheck
bun run sources:check                    # test every manga source against the live sites
bun run sources:check --record kiryuu    # same for one source, and refresh its test fixture
bun run dev                    # needs server/.env, see .env.example
bun run db:push                # applies schema.sql to DATABASE_URL
```

Tests get fake environment values from `tests/setup.ts`, so they need no `.env`.

Run from `app/`. If `flutter` is not found, it is in `~/development/flutter/bin`:

```sh
flutter run -d linux                                          # or -d <phone id> from `flutter devices`
flutter test
flutter test test/services/library_service_test.dart          # one test file
flutter analyze && dart format lib test
dart run build_runner build                                   # after changing lib/database/
flutter build apk --release --target-platform android-arm64
flutter build linux --release
```

## Architecture

```
Flutter app (SQLite, offline-first) -> Caddy -> Bun API -> Neon          accounts, library, progress
             |                                          -> source sites  search, details, chapters, page lists
             +-> source sites                                            images only
```

- Sources are our own TypeScript adapters inside the Bun server: Komiku, Kiryuu and Shinigami. Mihon/Keiyoushi extensions are not supported.
- To add a source: write `src/sources/<id>.ts` with `defineSource`, add it to `src/sources/index.ts`, then record its fixture. The shared contract in `tests/sources/` tests it automatically. Adapters contain only what is specific to their site; rate limits, timeouts, redirects, key and result checks, and errors live in `define-source.ts` and `utils/site-client.ts`.
- The API accepts a known source ID plus keys, never a URL to fetch. Each adapter contacts only its own fixed hosts.
- User data is keyed by `source_id`, `manga_key` and `chapter_key`. Keys never contain a domain, because the sites change theirs.
- Sync pulls use a per-user server sequence, never timestamps. `updated_at` only decides which edit wins.
- In the app, screens read drift streams and write through `lib/services/`. Every write must mark its row `dirty` and keep `updated_at` increasing; `LibraryService` does both. A `deleted` library row stays, because history shows its title and cover.
- Never run containers on this PC. Development and deployment containers use rootless Podman on the shared homelab host (`ssh albedo`).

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
