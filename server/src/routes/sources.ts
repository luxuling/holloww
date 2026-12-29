import { Hono } from 'hono'
import { z } from 'zod'

import { limitUser } from '../middleware/limit-user.ts'
import { requireUser } from '../middleware/require-user.ts'
import type { Auth } from '../services/auth.ts'
import type { Source } from '../types/source.ts'
import { createJsonCache } from '../utils/json-cache.ts'
import { SourceError } from '../utils/source-error.ts'

const MAX_CACHE_LENGTH = 16 * 1024 * 1024
const MINUTE = 60

const pageSchema = z.coerce.number().int().min(1).max(1000).default(1)
const listQuerySchema = z.object({ sort: z.enum(['popular', 'latest']).default('popular'), page: pageSchema })
const searchQuerySchema = z.object({ q: z.string().trim().min(1).max(100), page: pageSchema })

export const createSourcesRoute = (auth: Auth, sources: Source[]) => {
  const route = new Hono()
  const cache = createJsonCache({ maxLength: MAX_CACHE_LENGTH })

  const getSource = (id: string) => {
    const source = sources.find((candidate) => candidate.id === id)
    if (!source) throw new SourceError(id, 'not-found', 'unknown source')

    return source
  }

  const respond = async (key: unknown[], minutes: number, read: () => Promise<unknown>) => {
    const json = await cache.get(JSON.stringify(key), minutes * MINUTE, read)

    return new Response(json, { headers: { 'Content-Type': 'application/json' } })
  }

  route.use('/sources/*', requireUser(auth), limitUser({ perMinute: 60, atOnce: 6 }))

  route.get('/sources', (c) => c.json(sources.map(({ id, name }) => ({ id, name }))))

  route.get('/sources/:source/manga', (c) => {
    const source = getSource(c.req.param('source'))
    const { sort, page } = listQuerySchema.parse(c.req.query())

    return respond(['list', source.id, sort, page], 5, () => source.list(sort, page))
  })

  route.get('/sources/:source/search', (c) => {
    const source = getSource(c.req.param('source'))
    const { q, page } = searchQuerySchema.parse(c.req.query())

    return respond(['search', source.id, q.toLowerCase(), page], 5, () => source.search(q, page))
  })

  route.get('/sources/:source/manga/:manga', (c) => {
    const { manga, ...params } = c.req.param()
    const source = getSource(params.source)

    return respond(['details', source.id, manga], 30, () => source.getDetails(manga))
  })

  route.get('/sources/:source/manga/:manga/chapters', (c) => {
    const { manga, ...params } = c.req.param()
    const source = getSource(params.source)

    return respond(['chapters', source.id, manga], 5, () => source.getChapters(manga))
  })

  route.get('/sources/:source/manga/:manga/chapters/:chapter/pages', (c) => {
    const { manga, chapter, ...params } = c.req.param()
    const source = getSource(params.source)

    return respond(['pages', source.id, manga, chapter], 10, () => source.getPageUrls(manga, chapter))
  })

  return route
}
