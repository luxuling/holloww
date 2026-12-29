import type { Pool } from 'pg'

import { withTransaction } from '../utils/transaction.ts'

export const isSignupOpen = async (pool: Pool) => {
  const { rows } = await pool.query<{ signup_open: boolean }>('select signup_open from settings')

  return rows[0]?.signup_open === true
}

export const setSignupOpen = (pool: Pool, open: boolean) => pool.query('update settings set signup_open = $1', [open])

const setBlocked = async (pool: Pool, email: string, blocked: boolean) => {
  const { rows } = await pool.query<{ id: string }>(
    'update "user" set blocked = $2 where email = lower($1) returning id',
    [email, blocked],
  )
  if (!rows[0]) throw new Error('no account has this email')

  return rows[0].id
}

export const blockUser = async (pool: Pool, email: string) => {
  const userId = await setBlocked(pool, email, true)
  await pool.query('delete from session where "userId" = $1', [userId])
}

export const unblockUser = (pool: Pool, email: string) => setBlocked(pool, email, false)

export const removeExpiredData = (pool: Pool) =>
  withTransaction(pool, async (client) => {
    await client.query(`delete from "user" where not "emailVerified" and "createdAt" < now() - interval '7 days'`)
    await client.query('delete from session where "expiresAt" < now()')
    await client.query('delete from verification where "expiresAt" < now()')
  })
