import type { z } from 'zod'

import { SourceError } from './source-error.ts'

const TIMEOUT_MS = 15_000
const MAX_QUEUE_MS = 10_000
const MAX_REDIRECTS = 3
const MAX_RESPONSE_BYTES = 32 * 1024 * 1024
const USER_AGENT =
  'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36'

export interface Relay {
  url: string
  token: string
}

interface SiteClientOptions {
  sourceId: string
  baseUrl: string
  requestsPerSecond: number
  relay?: Relay
}

type Query = Record<string, string | number | string[]>

interface RequestOptions {
  query?: Query
  form?: Record<string, string>
}

export type SiteClient = ReturnType<typeof createSiteClient>

const buildUrl = (baseUrl: string, path: string, query: Query = {}) => {
  const url = new URL(baseUrl + path)

  for (const [name, value] of Object.entries(query)) {
    for (const item of [value].flat()) url.searchParams.append(name, String(item))
  }

  return url
}

const toFormData = (fields: Record<string, string>) => {
  const form = new FormData()
  for (const [name, value] of Object.entries(fields)) form.append(name, value)

  return form
}

const createRateLimiter = (sourceId: string, requestsPerSecond: number) => {
  let nextSlot = 0

  return async () => {
    const now = Date.now()
    const slot = Math.max(now, nextSlot)
    if (slot - now > MAX_QUEUE_MS) throw new SourceError(sourceId, 'unavailable', 'too many waiting requests')

    nextSlot = slot + 1000 / requestsPerSecond
    await Bun.sleep(slot - now)
  }
}

export const createSiteClient = ({ sourceId, baseUrl, requestsPerSecond, relay }: SiteClientOptions) => {
  const waitForSlot = createRateLimiter(sourceId, requestsPerSecond)
  const { origin } = new URL(baseUrl)

  const send = async (url: URL, form?: FormData) => {
    await waitForSlot()

    const res = await fetch(relay?.url ?? url, {
      method: form ? 'POST' : 'GET',
      body: form,
      headers: {
        'User-Agent': USER_AGENT,
        ...(relay && { 'X-Relay-Url': url.href, 'X-Relay-Token': relay.token }),
      },
      redirect: 'manual',
      signal: AbortSignal.timeout(TIMEOUT_MS),
    }).catch((cause: unknown) => {
      throw new SourceError(sourceId, 'unavailable', `no response from ${url.host}`, { cause })
    })

    // Cloudflare or the relay itself answered, for example because the daily limit is used up.
    if (relay && !res.headers.has('X-Relayed')) {
      throw new SourceError(sourceId, 'unavailable', `relay returned ${res.status}`)
    }

    return res
  }

  const followRedirects = async (url: URL, form?: FormData) => {
    let current = url
    let res = await send(current, form)

    for (let hop = 0; hop < MAX_REDIRECTS; hop++) {
      const location = res.headers.get('location')
      if (res.status < 300 || res.status >= 400 || !location) return res

      current = new URL(location, current)
      if (current.origin !== origin) {
        throw new SourceError(sourceId, 'changed', `site redirects to ${current.origin}`)
      }
      res = await send(current)
    }

    throw new SourceError(sourceId, 'changed', 'too many redirects')
  }

  const readText = async (res: Response) => {
    const chunks: Uint8Array[] = []
    let size = 0

    for await (const chunk of res.body ?? []) {
      size += chunk.length
      if (size > MAX_RESPONSE_BYTES) throw new SourceError(sourceId, 'changed', 'response is too large')
      chunks.push(chunk)
    }

    return new TextDecoder().decode(Buffer.concat(chunks))
  }

  const getText = async (path: string, { query, form }: RequestOptions = {}) => {
    const url = buildUrl(baseUrl, path, query)
    const res = await followRedirects(url, form && toFormData(form))

    if (res.status === 404) throw new SourceError(sourceId, 'not-found', 'page does not exist')
    if (!res.ok) throw new SourceError(sourceId, 'unavailable', `site returned ${res.status}`)

    return readText(res)
  }

  const getJson = async <T extends z.ZodType>(path: string, schema: T, options?: RequestOptions): Promise<z.infer<T>> => {
    const text = await getText(path, options)

    try {
      return schema.parse(JSON.parse(text))
    } catch (cause) {
      throw new SourceError(sourceId, 'changed', 'unexpected response', { cause })
    }
  }

  return { origin, getText, getJson }
}
