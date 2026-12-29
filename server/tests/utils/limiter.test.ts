import { afterEach, expect, setSystemTime, test } from 'bun:test'

import { createLimiter } from '../../src/utils/limiter.ts'

afterEach(() => void setSystemTime())

test('allows the maximum per key and starts again when the window ends', () => {
  setSystemTime(1_000_000)
  const { take } = createLimiter({ max: 2, seconds: 10 })

  expect([take('a'), take('a'), take('a'), take('b')]).toEqual([true, true, false, true])

  setSystemTime(1_010_000)
  expect(take('a')).toBe(true)
})

test('reset forgets a key', () => {
  const { take, reset } = createLimiter({ max: 1, seconds: 10 })
  take('a')
  reset('a')

  expect(take('a')).toBe(true)
})
