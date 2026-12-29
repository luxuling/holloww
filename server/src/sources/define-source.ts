import { z } from 'zod'

import { env } from '../env.ts'
import {
  chapterSchema,
  mangaDetailsSchema,
  mangaListSchema,
  pageUrlsSchema,
  type Source,
} from '../types/source.ts'
import { createSiteClient, type SiteClient } from '../utils/site-client.ts'
import { createQueue } from '../utils/queue.ts'
import { SourceError } from '../utils/source-error.ts'

interface SourceDefinition {
  id: string
  name: string
  baseUrl: string
  requestsPerSecond: number
  mangaKey: RegExp
  chapterKey: RegExp
  create: (site: SiteClient) => Omit<Source, 'id' | 'name'>
}

const relay =
  env.SOURCE_RELAY_URL && env.SOURCE_RELAY_TOKEN
    ? { url: env.SOURCE_RELAY_URL, token: env.SOURCE_RELAY_TOKEN }
    : undefined

export const defineSource = (definition: SourceDefinition): Source => {
  const { id, name, requestsPerSecond } = definition
  const baseUrl = process.env[`SOURCE_${id.toUpperCase()}_URL`] ?? definition.baseUrl
  const adapter = definition.create(createSiteClient({ sourceId: id, baseUrl, requestsPerSecond, relay }))

  // Kiryuu sends 17 MB for its longest series, so several at once would use up the container's memory.
  const loadChapters = createQueue({
    atOnce: 1,
    maxWaiting: 20,
    createFullError: () => new SourceError(id, 'unavailable', 'too many waiting chapter lists'),
  })

  const mangaKeySchema = z.string().regex(definition.mangaKey)
  const chapterKeySchema = z.string().regex(definition.chapterKey)
  const listSchema = mangaListSchema.extend({
    items: z.array(mangaListSchema.shape.items.element.extend({ key: mangaKeySchema })),
  })
  const detailsSchema = mangaDetailsSchema.extend({ key: mangaKeySchema })
  const chaptersSchema = z.array(chapterSchema.extend({ key: chapterKeySchema }))

  const checkKey = (schema: z.ZodType, key: string) => {
    if (!schema.safeParse(key).success) throw new SourceError(id, 'not-found', 'invalid key')
  }

  const checkResult = <T extends z.ZodType>(schema: T, result: unknown, what: string): z.infer<T> => {
    const parsed = schema.safeParse(result)
    if (!parsed.success) {
      throw new SourceError(id, 'changed', `invalid ${what}`, { cause: parsed.error })
    }

    return parsed.data
  }

  return {
    id,
    name,

    list: async (sort, page) => {
      const list = checkResult(listSchema, await adapter.list(sort, page), `${sort} list`)
      if (page === 1 && list.items.length === 0) throw new SourceError(id, 'changed', `empty ${sort} list`)

      return list
    },

    search: async (query, page) => checkResult(listSchema, await adapter.search(query, page), 'search results'),

    getDetails: async (mangaKey) => {
      checkKey(mangaKeySchema, mangaKey)

      return checkResult(detailsSchema, await adapter.getDetails(mangaKey), 'details')
    },

    getChapters: async (mangaKey) => {
      checkKey(mangaKeySchema, mangaKey)
      const chapters = checkResult(chaptersSchema, await loadChapters(() => adapter.getChapters(mangaKey)), 'chapters')

      return chapters.toSorted((a, b) => b.number - a.number)
    },

    getPageUrls: async (mangaKey, chapterKey) => {
      checkKey(mangaKeySchema, mangaKey)
      checkKey(chapterKeySchema, chapterKey)

      return checkResult(pageUrlsSchema, await adapter.getPageUrls(mangaKey, chapterKey), 'pages')
    },
  }
}
