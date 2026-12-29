import { expect, test } from 'bun:test'

import { createQueue } from '../../src/utils/queue.ts'

test('runs a few jobs at once, continues after failures and refuses too many', async () => {
  const run = createQueue({ atOnce: 2, maxWaiting: 3, createFullError: () => new Error('full') })
  let running = 0
  let most = 0

  const job = (fails: boolean) => async () => {
    most = Math.max(most, ++running)
    await Bun.sleep(5)
    running--
    if (fails) throw new Error('job failed')
  }

  const results = await Promise.allSettled([true, false, true, false, false, false].map((fails) => run(job(fails))))

  expect(results.map((result) => result.status)).toEqual([
    'rejected', 'fulfilled', 'rejected', 'fulfilled', 'fulfilled', 'rejected',
  ])
  expect(most).toBe(2)
  await expect(run(async () => 'done')).resolves.toBe('done')
})
