import assert from 'node:assert/strict'

import type { Source } from '../../src/types/source.ts'

export const runContract = async (source: Source) => {
  const popular = await source.list('popular', 1)
  const latest = await source.list('latest', 1)
  const secondPage = await source.list('popular', 2)
  assert(popular.hasNextPage, 'popular list has a second page')
  assert.notEqual(secondPage.items[0]?.key, popular.items[0]?.key, 'pages differ')

  const known = popular.items[0]
  assert(known)
  const found = await source.search(known.title, 1)
  assert(found.items.some((item) => item.key === known.key), `search finds "${known.title}"`)

  const nothing = await source.search('zzqqxxyy', 1)
  assert.deepEqual(nothing, { items: [], hasNextPage: false }, 'search without matches is empty')

  const manga = latest.items.at(-1)
  assert(manga)
  const details = await source.getDetails(manga.key)
  assert.equal(details.key, manga.key, 'details belong to the requested manga')
  assert.equal(details.title, manga.title, 'details and list agree on the title')

  const chapters = await source.getChapters(manga.key)
  const chapter = chapters[0]
  assert(chapter, `"${manga.title}" has chapters`)
  assert.equal(new Set(chapters.map((item) => item.key)).size, chapters.length, 'chapter keys are unique')

  const pageUrls = await source.getPageUrls(manga.key, chapter.key)

  return { manga, chapters, pageUrls }
}
