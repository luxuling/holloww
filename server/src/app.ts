import { Hono } from 'hono'
import { ZodError } from 'zod'

import { requireUser } from './middleware/require-user.ts'
import type { Auth } from './services/auth.ts'

// NOTE: Better Auth has more endpoints, including ones that create accounts. Expose only what the app uses.
const authEndpoints = [
  'POST /auth/sign-up/email',
  'POST /auth/sign-in/email',
  'POST /auth/sign-out',
  'GET /auth/get-session',
  'POST /auth/email-otp/request-password-reset',
  'POST /auth/email-otp/reset-password',
  'POST /auth/delete-user',
]

export const createApp = (auth: Auth) => {
  const app = new Hono()

  app.get('/health', (c) => c.json({ ok: true }))

  app.all('/auth/*', (c) =>
    authEndpoints.includes(`${c.req.method} ${c.req.path}`) ? auth.handler(c.req.raw) : c.notFound(),
  )

  app.get('/me', requireUser(auth), (c) => c.json({ id: c.get('userId') }))

  app.notFound((c) => c.json({ error: 'not found' }, 404))

  app.onError((error, c) => {
    if (error instanceof ZodError) return c.json({ error: error.issues }, 400)

    console.error(error)

    return c.json({ error: 'internal' }, 500)
  })

  return app
}
