import type { Pool, PoolClient } from 'pg'

import {
  type ChapterProgress,
  type LibraryEntry,
  MAX_SYNC_ROWS,
  type SyncChanges,
  type SyncRequest,
  type SyncResponse,
} from '../types/sync.ts'
import { withTransaction } from '../utils/transaction.ts'

const MAX_STORED_LIBRARY = 5_000
const MAX_STORED_PROGRESS = 50_000

export class StorageFullError extends Error {}

type PulledRow = { seq: number } & (
  | { kind: 'library'; row: LibraryEntry }
  | { kind: 'progress'; row: ChapterProgress }
)

// The row lock taken here lasts until commit, so one user's syncs are numbered and committed in order.
const reserveSequence = async (client: PoolClient, userId: string, count: number) => {
  const { rows } = await client.query<{ first: number }>(
    `insert into sync_state as state (user_id, seq) values ($1, $2)
     on conflict (user_id) do update set seq = state.seq + $2
     returning seq - $2 as first`,
    [userId, count],
  )

  return rows[0]?.first
}

const pushLibrary = (client: PoolClient, userId: string, rows: LibraryEntry[], firstSeq: number, now: number) =>
  client.query(
    `insert into library
     select $1, "sourceId", "mangaKey", title, "coverUrl", favorite, categories,
       "addedAt", least("updatedAt", $4), deleted, $3 + position
     from rows from (jsonb_to_recordset($2) as (
       "sourceId" text, "mangaKey" text, title text, "coverUrl" text, favorite boolean, categories jsonb,
       "addedAt" bigint, "updatedAt" bigint, deleted boolean
     )) with ordinality as changes (
       "sourceId", "mangaKey", title, "coverUrl", favorite, categories, "addedAt", "updatedAt", deleted, position
     )
     on conflict (user_id, source_id, manga_key) do update set
       title = excluded.title,
       cover_url = excluded.cover_url,
       favorite = excluded.favorite,
       categories = excluded.categories,
       added_at = excluded.added_at,
       updated_at = excluded.updated_at,
       deleted = excluded.deleted,
       server_seq = excluded.server_seq
     where excluded.updated_at > library.updated_at`,
    [userId, JSON.stringify(rows), firstSeq, now],
  )

const pushProgress = (client: PoolClient, userId: string, rows: ChapterProgress[], firstSeq: number, now: number) =>
  client.query(
    `insert into progress
     select $1, "sourceId", "mangaKey", "chapterKey", "chapterName", "chapterNumber", "lastPage", read,
       case when "lastReadAt" is not null then least("lastReadAt", $4) end,
       least("updatedAt", $4), deleted, $3 + position
     from rows from (jsonb_to_recordset($2) as (
       "sourceId" text, "mangaKey" text, "chapterKey" text, "chapterName" text, "chapterNumber" double precision,
       "lastPage" integer, read boolean, "lastReadAt" bigint, "updatedAt" bigint, deleted boolean
     )) with ordinality as changes (
       "sourceId", "mangaKey", "chapterKey", "chapterName", "chapterNumber",
       "lastPage", read, "lastReadAt", "updatedAt", deleted, position
     )
     on conflict (user_id, source_id, manga_key, chapter_key) do update set
       chapter_name = excluded.chapter_name,
       chapter_number = excluded.chapter_number,
       last_page = excluded.last_page,
       read = excluded.read,
       last_read_at = excluded.last_read_at,
       updated_at = excluded.updated_at,
       deleted = excluded.deleted,
       server_seq = excluded.server_seq
     where excluded.updated_at > progress.updated_at`,
    [userId, JSON.stringify(rows), firstSeq, now],
  )

// Deleted rows count too, because they stay stored for the user's other devices.
const checkStorage = async (client: PoolClient, userId: string) => {
  const { rows } = await client.query<{ library: number; progress: number }>(
    `select (select count(*) from library where user_id = $1) as library,
       (select count(*) from progress where user_id = $1) as progress`,
    [userId],
  )
  if (rows.some(({ library, progress }) => library > MAX_STORED_LIBRARY || progress > MAX_STORED_PROGRESS)) {
    throw new StorageFullError()
  }
}

const push = (pool: Pool, userId: string, { library, progress }: SyncChanges) =>
  withTransaction(pool, async (client) => {
    const firstSeq = await reserveSequence(client, userId, library.length + progress.length)
    if (firstSeq === undefined) throw new Error('sync sequence was not reserved')

    const now = Date.now()
    await pushLibrary(client, userId, library, firstSeq, now)
    await pushProgress(client, userId, progress, firstSeq + library.length, now)
    await checkStorage(client, userId)
  })

const pull = async (pool: Pool, userId: string, cursor: number): Promise<SyncResponse> => {
  const { rows } = await pool.query<PulledRow>(
    `(select server_seq as seq, 'library' as kind, jsonb_build_object(
        'sourceId', source_id, 'mangaKey', manga_key, 'title', title, 'coverUrl', cover_url,
        'favorite', favorite, 'categories', categories, 'addedAt', added_at,
        'updatedAt', updated_at, 'deleted', deleted) as row
      from library where user_id = $1 and server_seq > $2 order by server_seq limit $3)
     union all
     (select server_seq, 'progress', jsonb_build_object(
        'sourceId', source_id, 'mangaKey', manga_key, 'chapterKey', chapter_key, 'chapterName', chapter_name,
        'chapterNumber', chapter_number, 'lastPage', last_page, 'read', read, 'lastReadAt', last_read_at,
        'updatedAt', updated_at, 'deleted', deleted)
      from progress where user_id = $1 and server_seq > $2 order by server_seq limit $3)
     order by seq limit $3`,
    [userId, cursor, MAX_SYNC_ROWS + 1],
  )
  const page = rows.slice(0, MAX_SYNC_ROWS)

  return {
    cursor: page.at(-1)?.seq ?? cursor,
    hasMore: rows.length > page.length,
    changes: {
      library: page.flatMap((item) => (item.kind === 'library' ? [item.row] : [])),
      progress: page.flatMap((item) => (item.kind === 'progress' ? [item.row] : [])),
    },
  }
}

// A cursor from the future means the database was restored from a backup, so the device must pull everything again.
const getValidCursor = async (pool: Pool, userId: string, cursor: number) => {
  const { rows } = await pool.query<{ seq: number }>('select seq from sync_state where user_id = $1', [userId])

  return cursor > (rows[0]?.seq ?? 0) ? 0 : cursor
}

export const sync = async (pool: Pool, userId: string, { cursor, changes }: SyncRequest) => {
  const validCursor = await getValidCursor(pool, userId, cursor)
  if (changes.library.length + changes.progress.length > 0) await push(pool, userId, changes)

  return pull(pool, userId, validCursor)
}
