import { beforeAll, beforeEach, expect, mock, spyOn, test } from 'bun:test'

import type { Source } from '../../src/types/source.ts'
import { SourceError } from '../../src/utils/source-error.ts'
import { createTestApp, resetDatabase } from '../helpers/test-app.ts'

const chapter = { key: '900.5', name: 'Chapter 900.5', number: 900.5, publishedAt: null }

const createSource = (id: string, changes: Partial<Source> = {}): Source => ({
  id,
  name: `Site ${id}`,
  list: async (sort, page) => ({ items: [{ key: `${sort}-${page}`, title: 'One Piece', coverUrl: null }], hasNextPage: true }),
  search: async (query, page) => ({ items: [{ key: `${query}-${page}`, title: 'Found', coverUrl: null }], hasNextPage: false }),
  getDetails: async (key) => ({ key, title: 'One Piece', coverUrl: null, description: '', status: 'ongoing', genres: [] }),
  getChapters: async () => [chapter],
  getPageUrls: async (mangaKey, chapterKey) => [`https://img.example.com/${mangaKey}/${chapterKey}/1.jpg`],
  ...changes,
})

let authorization = ''

const createClient = (...sources: Source[]) => {
  const { get } = createTestApp({ sources })

  return async (path: string) => {
    const res = await get(path, authorization)

    return { status: res.status, body: await res.json() }
  }
}

beforeAll(async () => {
  await resetDatabase()
  authorization = `Bearer ${await createTestApp().createUser('sources@example.com')}`
})

const logged = spyOn(console, 'error')
beforeEach(() => void logged.mockReset().mockImplementation(() => {}))

test.each([
  '/sources',
  '/sources/a/manga',
  '/sources/a/search?q=x',
  '/sources/a/manga/x',
  '/sources/a/manga/x/chapters',
  '/sources/a/manga/x/chapters/1/pages',
])('%s needs a signed-in user', async (path) => {
  const { get } = createTestApp({ sources: [createSource('a')] })

  expect((await get(path)).status).toBe(401)
})

test('every registered source is available without route changes', async () => {
  const get = createClient(createSource('a'), createSource('brand-new'))

  expect((await get('/sources')).body).toEqual([
    { id: 'a', name: 'Site a' },
    { id: 'brand-new', name: 'Site brand-new' },
  ])
  expect((await get('/sources/brand-new/manga')).status).toBe(200)
})

test('passes keys, sorting, search and page numbers to the source', async () => {
  const get = createClient(createSource('a'))

  expect((await get('/sources/a/manga')).body).toMatchObject({ items: [{ key: 'popular-1' }] })
  expect((await get('/sources/a/manga?sort=latest&page=3')).body).toMatchObject({ items: [{ key: 'latest-3' }] })
  expect((await get('/sources/a/search?q=%20solo%20leveling&page=2')).body).toMatchObject({ items: [{ key: 'solo leveling-2' }] })
  expect((await get('/sources/a/manga/one-piece')).body).toMatchObject({ key: 'one-piece' })
  expect((await get('/sources/a/manga/one-piece/chapters')).body).toEqual([chapter])
  expect((await get('/sources/a/manga/one-piece/chapters/900.5/pages')).body).toEqual([
    'https://img.example.com/one-piece/900.5/1.jpg',
  ])
})

test.each([
  '/sources/a/manga?page=0',
  '/sources/a/manga?page=abc',
  '/sources/a/manga?sort=random',
  '/sources/a/search',
  '/sources/a/search?q=%20',
])('%s is rejected as invalid', async (path) => {
  expect((await createClient(createSource('a'))(path)).status).toBe(400)
})

test('an unknown source is not found', async () => {
  expect(await createClient(createSource('a'))('/sources/nope/manga')).toEqual({
    status: 404,
    body: { error: 'not-found', source: 'nope' },
  })
})

test('repeated requests reach the site once, and different ones separately', async () => {
  const getChapters = mock(async () => [chapter])
  const get = createClient(createSource('a', { getChapters }), createSource('b', { getChapters }))
  await Promise.all([get('/sources/a/manga/x/chapters'), get('/sources/a/manga/x/chapters')])
  await get('/sources/a/manga/x/chapters')
  expect(getChapters).toHaveBeenCalledTimes(1)

  await get('/sources/a/manga/y/chapters')
  await get('/sources/b/manga/x/chapters')
  expect(getChapters).toHaveBeenCalledTimes(3)
})

test.each([
  ['not-found', 404, 0],
  ['changed', 502, 1],
  ['unavailable', 503, 1],
] as const)('a %s source answers %i while others keep working', async (kind, status, logs) => {
  const broken = createSource('broken', { list: () => Promise.reject(new SourceError('broken', kind, 'secret detail')) })
  const get = createClient(broken, createSource('a'))

  expect(await get('/sources/broken/manga')).toEqual({ status, body: { error: kind, source: 'broken' } })
  expect((await get('/sources/a/manga')).status).toBe(200)
  expect(logged).toHaveBeenCalledTimes(logs)
})

test('one user can make only a few requests at once and sixty a minute', async () => {
  const slow = createSource('a', { search: async () => Bun.sleep(100).then(() => ({ items: [], hasNextPage: false })) })
  const get = createClient(slow)

  const burst = await Promise.all(Array.from({ length: 8 }, (_, index) => get(`/sources/a/search?q=${index}`)))
  expect(burst.filter(({ status }) => status === 429)).toHaveLength(2)

  const statuses: number[] = []
  for (let request = 0; request < 55; request++) statuses.push((await get('/sources')).status)
  expect(statuses.filter((status) => status === 200)).toHaveLength(54)
  expect(statuses.at(-1)).toBe(429)
})
