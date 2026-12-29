interface RecordedResponse {
  status: number
  headers: Record<string, string>
  body: string
}

export type Fixture = Record<string, RecordedResponse>

export const fixturePath = (sourceId: string) =>
  Bun.fileURLToPath(new URL(`../fixtures/${sourceId}.json`, import.meta.url))

const requestKey = (input: string | URL | Request, init?: RequestInit) => {
  const form = init?.body instanceof FormData ? JSON.stringify([...init.body.entries()]) : ''

  // Through the relay every request has the same address, so use the one it is meant for.
  const url = new Headers(init?.headers).get('X-Relay-Url') ?? input

  return `${init?.method ?? 'GET'} ${url} ${form}`.trim()
}

const withFetch = async <T>(replacement: typeof fetch, run: () => Promise<T>) => {
  const original = globalThis.fetch
  globalThis.fetch = replacement

  try {
    return await run()
  } finally {
    globalThis.fetch = original
  }
}

const toFetch = (handler: (input: string | URL | Request, init?: RequestInit) => Promise<Response>) =>
  Object.assign(handler, { preconnect: fetch.preconnect })

export const recordFetch = async <T>(run: () => Promise<T>) => {
  const fixture: Fixture = {}
  const realFetch = globalThis.fetch

  const result = await withFetch(
    toFetch(async (input, init) => {
      const res = await realFetch(input, init)
      const body = await res.text()
      const location = res.headers.get('location')
      const headers: Record<string, string> = location ? { location } : {}
      fixture[requestKey(input, init)] = { status: res.status, headers, body }

      const relayed = res.headers.get('X-Relayed')

      return new Response(body, { status: res.status, headers: { ...headers, ...(relayed && { 'X-Relayed': relayed }) } })
    }),
    run,
  )

  return { fixture, result }
}

export const replayFetch = <T>(fixture: Fixture, run: () => Promise<T>) =>
  withFetch(
    toFetch(async (input, init) => {
      const key = requestKey(input, init)
      const recorded = fixture[key]
      if (!recorded) throw new Error(`no recorded response for ${key}`)

      return new Response(recorded.body, recorded)
    }),
    run,
  )

export const answerFetchWith = <T>(respond: () => Response, run: () => Promise<T>) =>
  withFetch(toFetch(async () => respond()), run)
