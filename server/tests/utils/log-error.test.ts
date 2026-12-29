import { expect, test } from 'bun:test'

import { pool } from '../../src/db.ts'
import { describeForLog } from '../../src/utils/log-error.ts'
import { SourceError } from '../../src/utils/source-error.ts'

test('a database error is described without the row', async () => {
  const error = await pool.query(`select 'secret-manga'::int`).catch((caught: unknown) => caught)

  expect(describeForLog(error)).toContain('22P02')
  expect(describeForLog(error)).not.toContain('secret-manga')
})

test('a source error is described without its cause', () => {
  const cause = new Error('GET https://site.test/search?q=secret-manga')

  expect(describeForLog(new SourceError('komiku', 'unavailable', 'no response', { cause }))).toBe(
    'source komiku unavailable: no response',
  )
})
