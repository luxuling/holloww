import { afterAll, beforeAll, describe, expect, setSystemTime, spyOn, test } from 'bun:test'

import { sources } from '../../src/sources/index.ts'
import type { Source } from '../../src/types/source.ts'
import { runContract } from './contract.ts'
import { answerFetchWith, fixturePath, replayFetch } from './fixtures.ts'

const sleep = spyOn(Bun, 'sleep')

beforeAll(() => {
  sleep.mockImplementation(async (ms) => {
    setSystemTime(Date.now() + Number(ms))
  })
})

afterAll(() => {
  sleep.mockRestore()
  setSystemTime()
})

const readSample = async (source: Source) => {
  const fixture = await Bun.file(fixturePath(source.id)).json()

  return replayFetch(fixture, () => runContract(source))
}

test('source ids are unique', () => {
  expect(new Set(sources.map((source) => source.id)).size).toBe(sources.length)
})

describe.each(sources.map((source) => [source.id, source] as const))('%s', (id, source) => {
  test('passes the contract with recorded responses', async () => {
    await readSample(source)
  })

  test('reports a changed site instead of returning empty results', async () => {
    const sample = await readSample(source)
    const [chapter] = sample.chapters
    if (!chapter) throw new Error('sample has no chapters')

    const calls: (() => Promise<unknown>)[] = [
      () => source.list('popular', 1),
      () => source.search('anything', 1),
      () => source.getDetails(sample.manga.key),
      () => source.getChapters(sample.manga.key),
      () => source.getPageUrls(sample.manga.key, chapter.key),
    ]

    for (const call of calls) {
      const failed = answerFetchWith(() => new Response('<html><body>New design</body></html>'), call)

      await expect(failed).rejects.toMatchObject({ sourceId: id, kind: 'changed' })
    }
  })

  test('rejects unsafe keys without contacting the site', async () => {
    const failOnRequest = () => {
      throw new Error('site was contacted')
    }

    for (const key of ['', '..', '../admin', 'a/b', 'a?b=c', 'https://example.com']) {
      await expect(answerFetchWith(failOnRequest, () => source.getDetails(key))).rejects.toMatchObject({
        kind: 'not-found',
      })
    }
  })
})
