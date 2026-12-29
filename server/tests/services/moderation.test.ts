import { beforeAll, expect, test } from 'bun:test'

import { pool } from '../../src/db.ts'
import { blockUser, removeExpiredData, unblockUser } from '../../src/services/moderation.ts'
import { createTestApp, resetDatabase } from '../helpers/test-app.ts'

const { post, getMe, signUp, signIn, requestCode, setPassword, lastCode, createUser } = createTestApp()

beforeAll(resetDatabase)

test('a blocked user is signed out and cannot return until unblocked', async () => {
  const email = 'blocked@example.com'
  const token = await createUser(email)
  await blockUser(pool, 'Blocked@example.com')

  expect((await getMe(`Bearer ${token}`)).status).toBe(401)
  const refused = await signIn(email)
  expect(refused.status).toBe(403)
  expect(await refused.json()).toMatchObject({ code: 'ACCOUNT_BLOCKED' })
  expect((await signIn(email, 'wrong password')).status).toBe(401)

  await requestCode(email)
  await setPassword(email, lastCode(email))
  expect((await signIn(email)).status).toBe(403)

  await unblockUser(pool, email)
  expect((await signIn(email)).status).toBe(200)
})

test('a session that survives the block does not work', async () => {
  const token = await createUser('race@example.com')
  await pool.query(`update "user" set blocked = true where email = 'race@example.com'`)

  expect((await getMe(`Bearer ${token}`)).status).toBe(401)
})

test('signing up cannot set the blocked field', async () => {
  const body = { email: 'sneaky@example.com', password: 'long enough', name: 'x', blocked: true }
  await post('/auth/sign-up/email', body)

  const { rows } = await pool.query(`select blocked from "user" where email = 'sneaky@example.com'`)
  expect(rows).not.toContainEqual({ blocked: true })
})

test('blocking an unknown email fails', async () => {
  await expect(blockUser(pool, 'nobody@example.com')).rejects.toThrow('no account')
})

test('cleanup removes only old unconfirmed accounts and expired sessions', async () => {
  await signUp('old@example.com')
  await signUp('fresh@example.com')
  const token = await createUser('confirmed@example.com')
  await pool.query(`update "user" set "createdAt" = now() - interval '8 days' where email <> 'fresh@example.com'`)
  await pool.query(`update session set "expiresAt" = now() - interval '1 day' where token <> $1`, [token.split('.')[0]])
  await removeExpiredData(pool)

  const { rows } = await pool.query<{ email: string }>('select email from "user"')
  const emails = rows.map((row) => row.email)
  expect(emails).toContain('fresh@example.com')
  expect(emails).toContain('confirmed@example.com')
  expect(emails).not.toContain('old@example.com')
  expect((await getMe(`Bearer ${token}`)).status).toBe(200)
  expect((await pool.query('select 1 from session where "expiresAt" < now()')).rowCount).toBe(0)
})
