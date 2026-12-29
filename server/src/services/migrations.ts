import { Glob } from 'bun'
import type { Pool } from 'pg'

import { withTransaction } from '../utils/transaction.ts'

const LOCK_ID = 4_815_162_342
const directory = Bun.fileURLToPath(new URL('../../migrations', import.meta.url))

export const migrate = async (pool: Pool) => {
  const names = (await Array.fromAsync(new Glob('*.sql').scan(directory))).toSorted()

  return withTransaction(pool, async (client) => {
    await client.query('select pg_advisory_xact_lock($1)', [LOCK_ID])
    await client.query(
      'create table if not exists migrations (name text primary key, applied_at timestamptz not null default now())',
    )

    const { rows } = await client.query<{ name: string }>('select name from migrations')
    const applied = new Set(rows.map((row) => row.name))
    const pending = names.filter((name) => !applied.has(name))

    for (const name of pending) {
      await client.query(await Bun.file(`${directory}/${name}`).text())
      await client.query('insert into migrations (name) values ($1)', [name])
    }

    return pending
  })
}
