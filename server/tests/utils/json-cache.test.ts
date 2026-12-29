import { afterEach, expect, setSystemTime, test } from 'bun:test'

import { createJsonCache } from '../../src/utils/json-cache.ts'

afterEach(() => void setSystemTime())

const createReader = () => {
  let reads = 0

  return { read: async () => ({ reads: ++reads }), count: () => reads }
}

test('reads again only after the entry expires', async () => {
  const cache = createJsonCache({ maxLength: 1000 })
  const { read, count } = createReader()
  setSystemTime(1_000_000)
  await cache.get('a', 60, read)
  setSystemTime(1_059_000)
  await cache.get('a', 60, read)
  expect(count()).toBe(1)

  setSystemTime(1_060_000)
  expect(await cache.get('a', 60, read)).toBe('{"reads":2}')
})

test('identical requests at the same time share one read', async () => {
  const cache = createJsonCache({ maxLength: 1000 })
  const { read, count } = createReader()
  await Promise.all([cache.get('a', 60, read), cache.get('a', 60, read), cache.get('b', 60, read)])

  expect(count()).toBe(2)
})

test('failures are not kept', async () => {
  const cache = createJsonCache({ maxLength: 1000 })
  await expect(cache.get('a', 60, () => Promise.reject(new Error('down')))).rejects.toThrow('down')

  expect(await cache.get('a', 60, async () => 'up')).toBe('"up"')
})

test('drops the oldest entries to stay within its size', async () => {
  const cache = createJsonCache({ maxLength: 25 })
  const { read, count } = createReader()
  await cache.get('a', 60, read)
  await cache.get('b', 60, read)
  await cache.get('c', 60, read)
  await cache.get('c', 60, read)
  expect(count()).toBe(3)

  await cache.get('a', 60, read)
  expect(count()).toBe(4)
})

test('an entry larger than the cache does not empty it', async () => {
  const cache = createJsonCache({ maxLength: 25 })
  const { read, count } = createReader()
  await cache.get('a', 60, read)
  await cache.get('large', 60, async () => 'x'.repeat(100))
  await cache.get('a', 60, read)

  expect(count()).toBe(1)
})
