import { beforeAll, expect, test } from 'bun:test'
import { getMigrations } from 'better-auth/db/migration'

import { pool } from '../../src/db.ts'
import { createAuth } from '../../src/services/auth.ts'
import { printEmail } from '../../src/services/email.ts'
import { migrate } from '../../src/services/migrations.ts'
import { resetDatabase } from '../helpers/test-app.ts'

beforeAll(resetDatabase)

test('running migrations again changes nothing', async () => {
  expect(await migrate(pool)).toEqual([])
})

test('migrations contain everything Better Auth needs', async () => {
  const auth = createAuth({
    pool,
    secret: 'test-secret-that-is-at-least-32-chars-long',
    publicUrl: 'http://localhost:8787',
    signupOpen: false,
    sendEmail: printEmail,
  })
  const { toBeCreated, toBeAdded } = await getMigrations(auth.options)

  expect({ toBeCreated, toBeAdded }).toEqual({ toBeCreated: [], toBeAdded: [] })
})

test('every table with a user column is emptied when the user is deleted', async () => {
  const { rows } = await pool.query(`
    select c.table_name from information_schema.columns c
    where c.table_schema = 'public' and c.column_name in ('userId', 'user_id')
      and not exists (
        select 1 from pg_constraint fk
        join pg_attribute a on a.attrelid = fk.conrelid and a.attnum = any (fk.conkey)
        where fk.contype = 'f' and fk.confdeltype = 'c' and fk.confrelid = '"user"'::regclass
          and fk.conrelid = format('%I', c.table_name)::regclass and a.attname = c.column_name
      )
  `)

  expect(rows).toEqual([])
})
