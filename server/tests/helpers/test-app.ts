import { pool } from '../../src/db.ts'
import { createApp } from '../../src/app.ts'
import { createAuth } from '../../src/services/auth.ts'
import type { Email } from '../../src/services/email.ts'
import { migrate } from '../../src/services/migrations.ts'
import { setSignupOpen } from '../../src/services/moderation.ts'
import type { Source } from '../../src/types/source.ts'

export const password = 'correct horse battery'

// Better Auth counts requests per address across all app instances, so every request gets a new one.
let requests = 0

interface PostOptions {
  token?: string
  ip?: string
}

export const resetDatabase = async () => {
  await pool.query('select 1').catch((cause: unknown) => {
    throw new Error('test database is not running, start it with: bun run db:test', { cause })
  })
  await pool.query('drop schema public cascade; create schema public')
  await migrate(pool)
  await setSignupOpen(pool, true)
}

interface TestAppOptions {
  sendEmail?: () => Promise<void>
  sources?: Source[]
}

export const createTestApp = ({ sendEmail, sources = [] }: TestAppOptions = {}) => {
  const emails: Email[] = []
  const app = createApp({
    auth: createAuth({
      pool,
      secret: 'test-secret-that-is-at-least-32-chars-long',
      publicUrl: 'http://localhost:8787',
      sendEmail: sendEmail ?? (async (email) => void emails.push(email)),
    }),
    pool,
    sources,
    contactEmail: 'contact@example.com',
  })

  const post = (path: string, body: object, { token, ip }: PostOptions = {}) => {
    const unique = `${requests >> 8}.${requests++ & 255}`

    return app.request(path, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'CF-Connecting-IP': ip ?? `10.0.${unique}`,
        'X-Forwarded-For': `10.1.${unique}`,
        ...(token && { Authorization: `Bearer ${token}` }),
      },
      body: JSON.stringify(body),
    })
  }

  const get = (path: string, authorization?: string) =>
    app.request(path, { headers: authorization ? { Authorization: authorization } : {} })

  const getMe = (authorization?: string) => get('/me', authorization)

  const lastCode = (email: string) => {
    const code = emails.findLast((sent) => sent.to === email)?.text.match(/^\d{6}$/m)?.[0]
    if (!code) throw new Error(`no code was sent to ${email}`)

    return code
  }

  const signUp = (email: string, secret = password) =>
    post('/auth/sign-up/email', { email, password: secret, name: 'Reader' })

  const requestCode = (email: string) => post('/auth/email-otp/request-password-reset', { email })

  const setPassword = (email: string, otp: string, newPassword = password) =>
    post('/auth/email-otp/reset-password', { email, otp, password: newPassword })

  const signIn = (email: string, secret = password) => post('/auth/sign-in/email', { email, password: secret })

  const getToken = async (email: string) => {
    const res = await signIn(email)
    const token = res.headers.get('set-auth-token')
    if (!token) throw new Error(`sign-in failed: ${await res.text()}`)

    return token
  }

  const createUser = async (email: string) => {
    await signUp(email)
    await requestCode(email)
    await setPassword(email, lastCode(email))

    return getToken(email)
  }

  return { app, emails, post, get, getMe, lastCode, signUp, requestCode, setPassword, signIn, getToken, createUser }
}
