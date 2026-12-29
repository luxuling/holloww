import { afterEach, expect, spyOn, test } from 'bun:test'

import config from '../../relay/wrangler.json'
import worker from '../../relay/worker.ts'
import { sources } from '../../src/sources/index.ts'
import { createSiteClient } from '../../src/utils/site-client.ts'
import { fixturePath } from '../sources/fixtures.ts'

const env = { RELAY_TOKEN: 'a-relay-token-that-is-long-enough-to-use', ALLOWED_ORIGINS: ['https://site.test'] }
const relay = { url: 'https://relay.test/', token: env.RELAY_TOKEN }
const network = spyOn(globalThis, 'fetch')

afterEach(() => void network.mockReset())

const call = (headers: Record<string, string>, init: RequestInit = {}) =>
  worker.fetch(new Request(relay.url, { ...init, headers }), env)

const answerSites = (respond: (url: string, init?: RequestInit) => Response) =>
  network.mockImplementation(
    Object.assign(async (input: unknown, init?: RequestInit) => respond(String(input), init), { preconnect: () => {} }),
  )

test.each([
  ['no token', { 'X-Relay-Url': 'https://site.test/' }],
  ['a wrong token', { 'X-Relay-Token': 'wrong', 'X-Relay-Url': 'https://site.test/' }],
  ['another host', { 'X-Relay-Token': env.RELAY_TOKEN, 'X-Relay-Url': 'https://other.test/' }],
  ['a lookalike host', { 'X-Relay-Token': env.RELAY_TOKEN, 'X-Relay-Url': 'https://site.test@other.test/' }],
  ['plain http', { 'X-Relay-Token': env.RELAY_TOKEN, 'X-Relay-Url': 'http://site.test/' }],
  ['no address', { 'X-Relay-Token': env.RELAY_TOKEN }],
])('refuses %s without contacting anyone', async (_name, headers) => {
  expect((await call(headers)).status).toBe(403)
  expect(network).not.toHaveBeenCalled()
})

test('refuses everyone when it has no token of its own', async () => {
  const request = new Request(relay.url, { headers: { 'X-Relay-Token': '', 'X-Relay-Url': 'https://site.test/' } })

  expect((await worker.fetch(request, { ...env, RELAY_TOKEN: '' })).status).toBe(403)
})

test('passes on nothing that describes the caller', async () => {
  answerSites(() => new Response('ok', { headers: { 'Set-Cookie': 'a=b' } }))
  const res = await call({
    'X-Relay-Token': env.RELAY_TOKEN,
    'X-Relay-Url': 'https://site.test/x',
    'User-Agent': 'browser',
    'CF-Connecting-IP': '203.0.113.7',
    'X-Forwarded-For': '203.0.113.7',
    Cookie: 'c=d',
  })

  const init = network.mock.calls[0]?.[1]
  expect([...new Headers(init?.headers).entries()]).toEqual([['user-agent', 'browser']])
  expect(init?.redirect).toBe('manual')
  expect(res.headers.get('set-cookie')).toBeNull()
})

test('may contact every address the sources use', async () => {
  for (const { id } of sources) {
    const requests = Object.keys(await Bun.file(fixturePath(id)).json())
    const origins = requests.map((request) => new URL(request.split(' ')[1] ?? '').origin)

    expect(config.vars.ALLOWED_ORIGINS).toEqual(expect.arrayContaining(origins))
  }
})

const createClient = () =>
  createSiteClient({ sourceId: 'test', baseUrl: 'https://site.test', requestsPerSecond: 1000, relay })

test('the server reaches a site only through the relay, also for forms and redirects', async () => {
  const direct: string[] = []
  const contacted: string[] = []
  const inWorker = Object.assign(
    async (input: unknown, init?: RequestInit) => {
      const url = String(input)
      if (url === relay.url) return worker.fetch(new Request(url, init), env)

      const viaRelay = init?.redirect === 'manual' && !init.signal
      if (!viaRelay) direct.push(url)
      contacted.push(`${init?.method} ${url}`)
      if (url.endsWith('/old')) return new Response(null, { status: 302, headers: { Location: '/new' } })

      const body = init?.body ? await new Response(init.body, { headers: new Headers(init.headers) }).formData() : null

      return new Response(`got ${body?.get('q') ?? 'nothing'}`)
    },
    { preconnect: () => {} },
  )
  network.mockImplementation(inWorker)

  expect(await createClient().getText('/old')).toBe('got nothing')
  expect(await createClient().getText('/form', { form: { q: 'one piece' } })).toBe('got one piece')
  expect(contacted).toEqual(['GET https://site.test/old', 'GET https://site.test/new', 'POST https://site.test/form'])
  expect(direct).toEqual([])
})

test.each([403, 404, 429, 500])('an answer %i that is not from the site means unavailable, with no direct attempt', async (status) => {
  answerSites(() => new Response('', { status }))

  await expect(createClient().getText('/x')).rejects.toMatchObject({ kind: 'unavailable' })
  expect(network.mock.calls.map(([input]) => String(input))).toEqual([relay.url])
})
