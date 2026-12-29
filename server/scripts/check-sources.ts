import { parseArgs } from 'node:util'

import { sources } from '../src/sources/index.ts'
import type { Source } from '../src/types/source.ts'
import { runContract } from '../tests/sources/contract.ts'
import { fixturePath, recordFetch } from '../tests/sources/fixtures.ts'

const { values, positionals } = parseArgs({
  options: { record: { type: 'boolean', default: false } },
  allowPositionals: true,
})

const checkImage = async (url: string | undefined) => {
  if (!url) throw new Error('no image to check')

  const res = await fetch(url, { signal: AbortSignal.timeout(15_000) })
  const type = res.headers.get('content-type')
  if (!res.ok || !type?.startsWith('image/')) throw new Error(`image returned ${res.status} ${type}: ${url}`)
}

const checkSource = async (source: Source) => {
  const { fixture, result } = await recordFetch(() => runContract(source))
  await checkImage(result.pageUrls[0])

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
