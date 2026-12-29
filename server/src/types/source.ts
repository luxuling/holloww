import { z } from 'zod'

// Sites also publish image addresses with raw spaces or http, which not every HTTP client accepts.
const imageUrlSchema = z
  .url({ protocol: /^https?$/ })
  .transform((url) => new URL(url).href.replace(/^http:/, 'https:'))

export const mangaSummarySchema = z.object({
  key: z.string(),
  title: z.string().min(1),
  coverUrl: imageUrlSchema.nullable(),
})

export const mangaListSchema = z.object({
  items: z.array(mangaSummarySchema),
  hasNextPage: z.boolean(),
})

export const mangaDetailsSchema = mangaSummarySchema.extend({
  description: z.string(),
  status: z.enum(['ongoing', 'completed', 'hiatus', 'unknown']),
  genres: z.array(z.string()),
})

export const chapterSchema = z.object({
  key: z.string(),
  name: z.string().min(1),
  number: z.number(),
  publishedAt: z.number().int().nullable(),
})

export const pageUrlsSchema = z.array(imageUrlSchema).min(1)

export type MangaSummary = z.infer<typeof mangaSummarySchema>
export type MangaList = z.infer<typeof mangaListSchema>
export type MangaDetails = z.infer<typeof mangaDetailsSchema>
export type MangaStatus = MangaDetails['status']
export type Chapter = z.infer<typeof chapterSchema>
export type ListSort = 'popular' | 'latest'

export interface Source {
  id: string
  name: string
  list: (sort: ListSort, page: number) => Promise<MangaList>
  search: (query: string, page: number) => Promise<MangaList>
  getDetails: (mangaKey: string) => Promise<MangaDetails>
  getChapters: (mangaKey: string) => Promise<Chapter[]>
  getPageUrls: (mangaKey: string, chapterKey: string) => Promise<string[]>
}
