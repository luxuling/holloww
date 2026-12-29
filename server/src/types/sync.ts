import { z } from 'zod'

export const MAX_SYNC_ROWS = 500

// Postgres cannot store these, and one such row would block every later sync of that device.
const isStorable = (value: string) => value.isWellFormed() && !value.includes('\0')

const text = (max: number) => z.string().max(max).refine(isStorable, 'contains unsupported characters')
const key = text(300).min(1)
const timestamp = z.number().int().nonnegative()

const libraryEntrySchema = z.object({
  sourceId: key,
  mangaKey: key,
  title: text(1000),
  coverUrl: z.url({ protocol: /^https$/ }).max(2000).refine(isStorable).nullable(),
  favorite: z.boolean(),
  categories: z.array(text(100)).max(100),
  addedAt: timestamp,
  updatedAt: timestamp,
  deleted: z.boolean(),
})

const progressSchema = z.object({
  sourceId: key,
  mangaKey: key,
  chapterKey: key,
  chapterName: text(1000),
  chapterNumber: z.number(),
  lastPage: z.number().int().min(0).max(100_000),
  read: z.boolean(),
  lastReadAt: timestamp.nullable(),
  updatedAt: timestamp,
  deleted: z.boolean(),
})

const hasUniqueKeys = (rows: { sourceId: string; mangaKey: string; chapterKey?: string }[]) =>
  new Set(rows.map((row) => JSON.stringify([row.sourceId, row.mangaKey, row.chapterKey]))).size === rows.length

const changesSchema = z
  .object({
    library: z.array(libraryEntrySchema).refine(hasUniqueKeys, 'contains the same manga twice'),
    progress: z.array(progressSchema).refine(hasUniqueKeys, 'contains the same chapter twice'),
  })
  .refine(({ library, progress }) => library.length + progress.length <= MAX_SYNC_ROWS, {
    message: `more than ${MAX_SYNC_ROWS} rows`,
  })

export const syncRequestSchema = z.object({ cursor: z.number().int().nonnegative(), changes: changesSchema })

export const syncResponseSchema = z.object({
  cursor: z.number().int(),
  hasMore: z.boolean(),
  changes: changesSchema,
})

export type LibraryEntry = z.infer<typeof libraryEntrySchema>
export type ChapterProgress = z.infer<typeof progressSchema>
export type SyncChanges = z.infer<typeof changesSchema>
export type SyncRequest = z.infer<typeof syncRequestSchema>

export type SyncResponse = z.infer<typeof syncResponseSchema>
