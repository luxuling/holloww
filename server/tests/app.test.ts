import { beforeAll, describe, expect, spyOn, test } from 'bun:test'
import { z } from 'zod'

import { pool } from '../src/db.ts'
import { setSignupOpen } from '../src/services/moderation.ts'
import { createTestApp, password, resetDatabase } from './helpers/test-app.ts'

const { app, emails, post, getMe, lastCode, signUp, requestCode, setPassword, signIn, getToken, createUser } =
  createTestApp()

beforeAll(resetDatabase)

const getUserFields = async (res: Response) =>
  Object.keys(z.object({ user: z.looseObject({}) }).parse(await res.json()).user).toSorted()

test('an oversized auth request is refused', async () => {
  expect((await signUp('large@example.com', 'x'.repeat(20_000))).status).toBe(413)
})

test('a database failure during sign-in answers 500 and logs no personal data', async () => {
  const email = 'private@example.com'
  await createUser(email)
  const logged = spyOn(console, 'error').mockImplementation(() => {})
  await pool.query(`alter table session add constraint broken check ("userId" = '') not valid`)
  const res = await signIn(email)
  await pool.query('alter table session drop constraint broken')
  const output = logged.mock.calls.flat().map((part) => Bun.inspect(part)).join('\n')
  logged.mockRestore()

  expect(res.status).toBe(500)
  expect(output).toContain('database error 23514')
  expect(output).not.toContain(email)
})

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
    const closed = createTestApp()
    await setSignupOpen(pool, false)
    const refused = await closed.signUp('closed@example.com')
    expect(refused.status).toBe(400)
    expect(await refused.json()).toMatchObject({ code: 'EMAIL_PASSWORD_SIGN_UP_DISABLED' })

    await closed.requestCode('closed@example.com')
    const viaCode = await closed.post('/auth/sign-in/email-otp', { email: 'closed@example.com', otp: '000000' })
    expect(viaCode.status).toBe(404)

    const { rowCount } = await pool.query(`select 1 from "user" where email = 'closed@example.com'`)
    expect(rowCount).toBe(0)
    expect(closed.emails).toEqual([])
    await setSignupOpen(pool, true)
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
    for (let attempt = 0; attempt < 11; attempt++) {
      const email = `x${attempt}@example.com`
      const res = await post('/auth/sign-in/email', { email, password: 'wrong' }, { ip: '192.0.2.1' })
      statuses.push(res.status)
    }

    expect(statuses.at(-1)).toBe(429)
  })
})

describe('limits per account', () => {
  test('password guesses from many addresses are limited, and a right password clears the count', async () => {
    const email = 'guessed@example.com'
    await createUser(email)
    const guess = async (secret: string) => (await signIn(email, secret)).status

    for (let attempt = 0; attempt < 9; attempt++) expect(await guess('wrong')).toBe(401)
    expect(await guess(password)).toBe(200)
    for (let attempt = 0; attempt < 10; attempt++) expect(await guess('wrong')).toBe(401)
    expect(await guess(password)).toBe(429)
    expect((await signIn('GUESSED@example.com')).status).toBe(429)

    await requestCode(email)
    await setPassword(email, lastCode(email))
    expect(await guess(password)).toBe(200)
  })

  test.each(['known-codes@example.com', 'unknown-codes@example.com'])('%s can ask for five codes', async (email) => {
    if (email.startsWith('known')) await signUp(email)
    const statuses: number[] = []
    for (let attempt = 0; attempt < 6; attempt++) statuses.push((await requestCode(email)).status)

    expect(statuses).toEqual([200, 200, 200, 200, 200, 429])
  })
})

describe('password reset', () => {
  test('wrong and expired codes look the same with and without an account', async () => {
    await createUser('real@example.com')

    const tryCodes = async (email: string) => {
      await requestCode(email)
      const wrong = []
      for (let attempt = 0; attempt < 5; attempt++) {
        const res = await setPassword(email, '000000')
        wrong.push([res.status, await res.json()])
      }

      await requestCode(email)
      await pool.query(`update verification set "expiresAt" = now() - interval '1 minute'`)
      const expired = await setPassword(email, '000000')

      return { wrong, expired: [expired.status, await expired.json()] }
    }

    const real = await tryCodes('real@example.com')
    expect(real).toEqual(await tryCodes('missing@example.com'))
    expect(real.wrong.map(([status]) => status)).toEqual([400, 400, 400, 403, 403])
  })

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
