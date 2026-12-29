import { Hono } from 'hono'
import { z } from 'zod'

import { userIdFromHeader } from '../auth.ts'
import { sql } from '../db.ts'

const mangaSchema = z.object({
  id: z.string(),
  source: z.string(),
  source_manga_key: z.string(),
  title: z.string(),
  cover_url: z.string().nullable(),
  favorite: z.boolean(),
  categories: z.array(z.string()),
  added_at: z.number().int(),
  updated_at: z.number().int(),
  deleted: z.boolean(),
})

const historySchema = z.object({
  id: z.string(),
  manga_id: z.string(),
  chapter_key: z.string(),
  chapter_number: z.number(),
  page: z.number().int(),
  last_read_at: z.number().int(),
  updated_at: z.number().int(),
  deleted: z.boolean(),
})

const syncSchema = z.object({
  last_pulled_at: z.number().int(),
  changes: z.object({
    manga: z.array(mangaSchema),
    history: z.array(historySchema),
  }),
})

type Manga = z.infer<typeof mangaSchema>
type History = z.infer<typeof historySchema>

const pushManga = (userId: string, row: Manga) =>
  sql`
    insert into manga (id, user_id, source, source_manga_key, title, cover_url,
      favorite, categories, added_at, updated_at, deleted)
    values (${row.id}, ${userId}, ${row.source}, ${row.source_manga_key},
      ${row.title}, ${row.cover_url}, ${row.favorite},
      ${JSON.stringify(row.categories)}, ${row.added_at}, ${row.updated_at},
      ${row.deleted})
    on conflict (id) do update set
      source = excluded.source,
      source_manga_key = excluded.source_manga_key,
      title = excluded.title,
      cover_url = excluded.cover_url,
      favorite = excluded.favorite,
      categories = excluded.categories,
      added_at = excluded.added_at,
      updated_at = excluded.updated_at,
      deleted = excluded.deleted
    where manga.user_id = ${userId}
      and excluded.updated_at >= manga.updated_at
  `

const pushHistory = (userId: string, row: History) =>
  sql`
    insert into history (id, user_id, manga_id, chapter_key, chapter_number,
      page, last_read_at, updated_at, deleted)
    values (${row.id}, ${userId}, ${row.manga_id}, ${row.chapter_key},
      ${row.chapter_number}, ${row.page}, ${row.last_read_at},
      ${row.updated_at}, ${row.deleted})
    on conflict (id) do update set
      manga_id = excluded.manga_id,
      chapter_key = excluded.chapter_key,
      chapter_number = excluded.chapter_number,
      page = excluded.page,
      last_read_at = excluded.last_read_at,
      updated_at = excluded.updated_at,
      deleted = excluded.deleted
    where history.user_id = ${userId}
      and excluded.updated_at >= history.updated_at
  `

export const syncRoute = new Hono()

syncRoute.post('/sync', async (c) => {
  const userId = await userIdFromHeader(c.req.header('authorization'))
  const { last_pulled_at, changes } = syncSchema.parse(await c.req.json())

  for (const row of changes.manga) await pushManga(userId, row)
  for (const row of changes.history) await pushHistory(userId, row)

  const now = Date.now()

  const manga = await sql`
    select * from manga
    where user_id = ${userId} and updated_at > ${last_pulled_at}
  `
  const history = await sql`
    select * from history
    where user_id = ${userId} and updated_at > ${last_pulled_at}
  `

  return c.json({ pulled_at: now, changes: { manga, history } })
})
