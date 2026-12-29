import { parseArgs } from 'node:util'

import { sources } from '../src/sources/index.ts'
import type { Source } from '../src/types/source.ts'
import { runContract } from '../tests/sources/contract.ts'
import { fixturePath, recordFetch } from '../tests/sources/fixtures.ts'

const { values, positionals } = parseArgs({
  options: { record: { type: 'boolean', default: false } },
  allowPositionals: true,
})

// Some hosts label images as plain binary data, so look at how the file starts instead.
const imageSignature = /^(\xff\xd8\xff|\x89PNG|GIF8|RIFF[^]{4}WEBP|[^]{4}ftypavi)/

const checkImage = async (url: string | undefined) => {
  if (!url) throw new Error('no image to check')

  const res = await fetch(url, { signal: AbortSignal.timeout(15_000) })
  const start = Buffer.from(await res.arrayBuffer()).toString('latin1', 0, 12)
  if (!res.ok || !imageSignature.test(start)) throw new Error(`no image at ${url}, status ${res.status}`)
}

const checkOldChapters = async (source: Source) => {
  const { items } = await source.list('popular', 1)
  const samples = items.slice(0, 3).map(async (manga) => {
    const chapters = await source.getChapters(manga.key)
    const firstPages = new Set<string>()

    for (const position of [0, 0.5, 1]) {
      const chapter = chapters[Math.floor((chapters.length - 1) * position)]
      if (!chapter) throw new Error(`"${manga.title}" has no chapters`)

      const [url] = await source.getPageUrls(manga.key, chapter.key)
      await checkImage(url).catch((cause: unknown) => {
        throw new Error(`"${manga.title}" ${chapter.name} (${chapter.key})`, { cause })
      })
      if (url) firstPages.add(url)
    }

    if (firstPages.size < Math.min(3, chapters.length)) throw new Error(`"${manga.title}" chapters share pages`)
  })

  await Promise.all(samples)
}

const checkSource = async (source: Source) => {
  const { fixture, result } = await recordFetch(() => runContract(source))
  await checkImage(result.pageUrls[0])
  await checkOldChapters(source)

  if (values.record) await Bun.write(fixturePath(source.id), JSON.stringify(fixture, null, 1))

  return `"${result.manga.title}", ${result.chapters.length} chapters, ${result.pageUrls.length} pages`
}

const unknown = positionals.filter((id) => !sources.some((source) => source.id === id))
if (unknown.length > 0) throw new Error(`unknown source: ${unknown.join(', ')}`)

const selected = positionals.length > 0 ? sources.filter((source) => positionals.includes(source.id)) : sources

for (const source of selected) {
  try {
    console.log(`OK    ${source.id}: ${await checkSource(source)}`)
  } catch (error) {
    process.exitCode = 1
    console.error(`FAIL  ${source.id}:`, error)
  }
}
