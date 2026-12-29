import { beforeAll, describe, expect, spyOn, test } from 'bun:test'
import { z } from 'zod'

import { pool } from '../src/db.ts'
import { createTestApp, password, resetDatabase } from './helpers/test-app.ts'

const { app, emails, post, getMe, lastCode, signUp, requestCode, setPassword, signIn, getToken, createUser } =
  createTestApp()

beforeAll(resetDatabase)

const getUserFields = async (res: Response) =>
  Object.keys(z.object({ user: z.looseObject({}) }).parse(await res.json()).user).toSorted()

test('health answers without auth', async () => {
  const res = await app.request('/health')

  expect(res.status).toBe(200)
})

describe('signup', () => {
  test('a new user can sign in only after entering the emailed code', async () => {
    const email = 'new@example.com'
    const created = await signUp(email)
    expect(created.status).toBe(200)
    expect(created.headers.get('set-auth-token')).toBeNull()
    expect((await signIn(email)).status).toBe(403)

    await requestCode(email)
    expect((await setPassword(email, lastCode(email))).status).toBe(200)
    expect((await getMe(`Bearer ${await getToken(email)}`)).status).toBe(200)
  })

  test('registering another person\'s email first gives no access once they join', async () => {
    const email = 'victim@example.com'
    await signUp(email, 'attacker password')
    await signUp(email)
    await requestCode(email)
    await setPassword(email, lastCode(email))

    expect((await signIn(email, 'attacker password')).status).toBe(401)
    expect((await signIn(email)).status).toBe(200)
  })

  test('a code stops working after three wrong attempts', async () => {
    const email = 'guess@example.com'
    await signUp(email)
    await requestCode(email)
    const code = lastCode(email)
    const wrong = code === '000000' ? '111111' : '000000'

    for (let attempt = 0; attempt < 3; attempt++) expect((await setPassword(email, wrong)).ok).toBe(false)

    expect((await setPassword(email, code)).ok).toBe(false)
  })

  test('a code works once', async () => {
    const email = 'once@example.com'
    await signUp(email)
    await requestCode(email)
    await setPassword(email, lastCode(email))

    expect((await setPassword(email, lastCode(email), 'another password')).ok).toBe(false)
  })

  test('codes and passwords are not stored in plain text', async () => {
    const email = 'stored@example.com'
    await signUp(email)
    await requestCode(email)
    const { rows } = await pool.query('select value from verification where identifier like $1', [`%${email}`])
    const accounts = await pool.query('select password from account')

    expect(rows).toHaveLength(1)
    expect(JSON.stringify(rows)).not.toContain(lastCode(email))
    expect(JSON.stringify(accounts.rows)).not.toContain(password)
  })

  test('signing up with a taken email looks the same as a new one', async () => {
    await createUser('taken@example.com')
    const taken = await signUp('taken@example.com')
    const fresh = await signUp('fresh@example.com')

    expect(taken.status).toBe(fresh.status)
    expect(await getUserFields(taken)).toEqual(await getUserFields(fresh))
  })

  test('is closed by default, with no other way in', async () => {
    const closed = createTestApp({ signupOpen: false })
    expect((await closed.signUp('closed@example.com')).ok).toBe(false)

    await closed.requestCode('closed@example.com')
    const viaCode = await closed.post('/auth/sign-in/email-otp', { email: 'closed@example.com', otp: '000000' })
    expect(viaCode.status).toBe(404)

    const { rowCount } = await pool.query(`select 1 from "user" where email = 'closed@example.com'`)
    expect(rowCount).toBe(0)
    expect(closed.emails).toEqual([])
  })

  test('still answers when the email provider is down, so the code can be resent', async () => {
    const failing = createTestApp({ sendEmail: () => Promise.reject(new Error('provider down')) })
    const logged = spyOn(console, 'error').mockImplementation(() => {})
    await failing.signUp('later@example.com')

    expect((await failing.requestCode('later@example.com')).status).toBe(200)
    expect(logged).toHaveBeenCalledTimes(1)
    logged.mockRestore()
  })
})

describe('sessions', () => {
  test.each([
    ['no token', undefined],
    ['an invalid token', 'Bearer nonsense'],
    ['a forged token', 'Bearer abc.def'],
    ['another scheme', 'Basic abc'],
  ])('%s is rejected with 401', async (_name, authorization) => {
    expect((await getMe(authorization)).status).toBe(401)
  })

  test('an expired token is rejected with 401', async () => {
    const token = await createUser('expired@example.com')
    await pool.query(
      `update session set "expiresAt" = now() - interval '1 minute'
       where "userId" = (select id from "user" where email = 'expired@example.com')`,
    )

    expect((await getMe(`Bearer ${token}`)).status).toBe(401)
  })

  test('signing out ends only that session', async () => {
    const phone = await createUser('devices@example.com')
    const desktop = await getToken('devices@example.com')
    await post('/auth/sign-out', {}, { token: phone })

    expect((await getMe(`Bearer ${phone}`)).status).toBe(401)
    expect((await getMe(`Bearer ${desktop}`)).status).toBe(200)
  })

  test('repeated sign-in attempts from one address are limited', async () => {
    const statuses: number[] = []
    for (let attempt = 0; attempt < 5; attempt++) {
      const res = await post('/auth/sign-in/email', { email: 'x@example.com', password: 'wrong' }, { ip: '192.0.2.1' })
      statuses.push(res.status)
    }

    expect(statuses.at(-1)).toBe(429)
  })
})

describe('password reset', () => {
  test('changes the password and signs out every device', async () => {
    const email = 'reset@example.com'
    const oldToken = await createUser(email)
    await requestCode(email)
    const reset = await setPassword(email, lastCode(email), 'a new password')

    expect(reset.status).toBe(200)
    expect((await getMe(`Bearer ${oldToken}`)).status).toBe(401)
    expect((await signIn(email)).status).toBe(401)
    expect((await signIn(email, 'a new password')).status).toBe(200)
  })

  test('does not reveal that an email has no account', async () => {
    await createUser('known@example.com')
    const known = await requestCode('known@example.com')
    const sentBefore = emails.length
    const unknown = await requestCode('nobody@example.com')

    expect(unknown.status).toBe(known.status)
    expect(await unknown.json()).toEqual(await known.json())
    expect(emails).toHaveLength(sentBefore)
  })
})

describe('account deletion', () => {
  test('needs the right password and removes the account and its sessions', async () => {
    const token = await createUser('delete@example.com')
    expect((await post('/auth/delete-user', { password: 'wrong password' }, { token })).ok).toBe(false)
    expect((await getMe(`Bearer ${token}`)).status).toBe(200)

    expect((await post('/auth/delete-user', { password }, { token })).status).toBe(200)
    expect((await getMe(`Bearer ${token}`)).status).toBe(401)
    const { rowCount } = await pool.query(`select 1 from "user" where email = 'delete@example.com'`)
    expect(rowCount).toBe(0)
  })
})
