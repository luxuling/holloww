import { z } from 'zod'

import type { Chapter, MangaStatus, MangaSummary } from '../types/source.ts'
import { defineSource } from './define-source.ts'

const LIST_SIZE = 30
const CHAPTER_LIMIT = 1000

const mangaSchema = z.object({
  manga_id: z.string(),
  title: z.string(),
  cover_portrait_url: z.string().nullable(),
  cover_image_url: z.string().nullable(),
})

const listSchema = z.object({
  data: z.array(mangaSchema),
  meta: z.object({ has_next: z.boolean() }),
})

const detailsSchema = z.object({
  data: mangaSchema.extend({
    description: z.string().nullable(),
    status: z.number(),
    taxonomy: z.record(z.string(), z.array(z.object({ name: z.string() }))),
  }),
})

const chaptersSchema = z.object({
  data: z.array(
    z.object({
      chapter_id: z.string(),
      chapter_title: z.string().nullable(),
      chapter_number: z.number(),
      release_date: z.string().nullable(),
    }),
  ),
  meta: z.object({ has_next: z.boolean(), next_cursor: z.string().nullish() }),
})

const pagesSchema = z.object({
  data: z.object({
    base_url: z.string(),
    chapter: z.object({ path: z.string(), data: z.array(z.string()) }),
  }),
})

const statuses: Record<number, MangaStatus> = { 1: 'ongoing', 2: 'completed', 3: 'hiatus' }

const toSummary = (manga: z.infer<typeof mangaSchema>): MangaSummary => ({
  key: manga.manga_id,
  title: manga.title,
  coverUrl: manga.cover_portrait_url || manga.cover_image_url || null,
})

const toChapter = (chapter: z.infer<typeof chaptersSchema>['data'][number]): Chapter => ({
  key: chapter.chapter_id,
  name: `Chapter ${chapter.chapter_number} ${chapter.chapter_title ?? ''}`.trim(),
  number: chapter.chapter_number,
  publishedAt: chapter.release_date ? Date.parse(chapter.release_date) : null,
})

export const shinigami = defineSource({
  id: 'shinigami',
  name: 'Shinigami',
  baseUrl: 'https://api.shinigami.io/v1',
  requestsPerSecond: 3,
  mangaKey: /^[\da-f-]{36}$/,
  chapterKey: /^[\da-f-]{36}$/,

  create: (site) => {
    const getList = async (page: number, query: Record<string, string>) => {
      const { data, meta } = await site.getJson('/manga/list', listSchema, {
        query: { limit: LIST_SIZE, offset: (page - 1) * LIST_SIZE, ...query },
      })

      return { items: data.map(toSummary), hasNextPage: meta.has_next }
    }

    return {
      list: (sort, page) => getList(page, { sort: sort === 'popular' ? 'popularity' : 'latest' }),

      search: (query, page) => getList(page, { q: query }),

      getDetails: async (mangaKey) => {
        const { data } = await site.getJson(`/manga/detail/${mangaKey}`, detailsSchema)

        return {
          ...toSummary(data),
          description: data.description ?? '',
          status: statuses[data.status] ?? 'unknown',
          genres: (data.taxonomy.Genre ?? []).map((genre) => genre.name),
        }
      },

      getChapters: async (mangaKey) => {
        const chapters: Chapter[] = []
        let cursor: string | null | undefined

        do {
          const { data, meta } = await site.getJson(`/chapter/${mangaKey}/list`, chaptersSchema, {
            query: { limit: CHAPTER_LIMIT, ...(cursor && { cursor }) },
          })
          chapters.push(...data.map(toChapter))
          cursor = meta.has_next ? meta.next_cursor : null
        } while (cursor)

        return chapters
      },

      getPageUrls: async (_mangaKey, chapterKey) => {
        const { data } = await site.getJson(`/chapter/detail/${chapterKey}`, pagesSchema)

        return data.chapter.data.map((file) => data.base_url + data.chapter.path + file)
      },
    }
  },
})
