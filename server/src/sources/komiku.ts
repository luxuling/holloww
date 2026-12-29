import { z } from 'zod'

import type { MangaStatus, MangaSummary } from '../types/source.ts'
import { defineSource } from './define-source.ts'

const comicSchema = z.object({
  slug: z.string(),
  title: z.string(),
  thumbnail: z.object({ variants: z.record(z.string(), z.string()) }).nullable(),
})

const listSchema = z.object({
  items: z.array(comicSchema),
  page: z.number(),
  per_page: z.number(),
  total: z.number(),
})

const detailsSchema = z.object({
  comic: comicSchema.extend({
    synopsis: z.string().nullable(),
    status: z.object({ slug: z.string() }).nullable(),
    genres: z.array(z.object({ name: z.string() })),
  }),
})

const chaptersSchema = z.object({
  chapters: z.array(
    z.object({ number: z.number(), slug: z.string(), published_at: z.string().nullable() }),
  ),
})

const pagesSchema = z.object({ pages: z.array(z.object({ src: z.string() })) })

const statuses: Record<string, MangaStatus> = {
  ongoing: 'ongoing',
  completed: 'completed',
  hiatus: 'hiatus',
}

const toSummary = (comic: z.infer<typeof comicSchema>): MangaSummary => ({
  key: comic.slug,
  title: comic.title,
  coverUrl: Object.values(comic.thumbnail?.variants ?? {})[0] ?? null,
})

const toList = (result: z.infer<typeof listSchema>) => ({
  items: result.items.map(toSummary),
  hasNextPage: result.page * result.per_page < result.total,
})

export const komiku = defineSource({
  id: 'komiku',
  name: 'Komiku',
  baseUrl: 'https://komiku.to/api',
  requestsPerSecond: 2,
  mangaKey: /^[\w-]+$/,
  chapterKey: /^[\w-]+(\.[\w-]+)*$/,

  create: (site) => ({
    list: async (sort, page) => toList(await site.getJson('/comics', listSchema, { query: { sort, page } })),

    search: async (query, page) =>
      toList(await site.getJson('/search', listSchema, { query: { q: query, page } })),

    getDetails: async (mangaKey) => {
      const { comic } = await site.getJson(`/comics/${mangaKey}`, detailsSchema)

      return {
        ...toSummary(comic),
        description: comic.synopsis ?? '',
        status: statuses[comic.status?.slug ?? ''] ?? 'unknown',
        genres: comic.genres.map((genre) => genre.name),
      }
    },

    getChapters: async (mangaKey) => {
      const { chapters } = await site.getJson(`/comics/${mangaKey}/chapters`, chaptersSchema)

      return chapters.map((chapter) => {
        const key = chapter.slug.replace(/^chapter-/, '')

        return {
          key,
          name: `Chapter ${key}`,
          number: chapter.number,
          publishedAt: chapter.published_at ? Date.parse(chapter.published_at) : null,
        }
      })
    },

    getPageUrls: async (mangaKey, chapterKey) => {
      const { pages } = await site.getJson(`/comics/${mangaKey}/chapters/${chapterKey}/pages`, pagesSchema)

      return pages.map((page) => page.src)
    },
  }),
})
