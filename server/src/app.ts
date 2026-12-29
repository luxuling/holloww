import { Hono } from 'hono'
import { HTTPException } from 'hono/http-exception'
import type { Pool } from 'pg'
import { ZodError } from 'zod'

import { requireUser } from './middleware/require-user.ts'
import { createSyncRoute } from './routes/sync.ts'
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

export const createApp = (auth: Auth, pool: Pool) => {
  const app = new Hono()

  app.get('/health', (c) => c.json({ ok: true }))

  app.all('/auth/*', (c) =>
    authEndpoints.includes(`${c.req.method} ${c.req.path}`) ? auth.handler(c.req.raw) : c.notFound(),
  )

  app.get('/me', requireUser(auth), (c) => c.json({ id: c.get('userId') }))

  app.route('/', createSyncRoute(auth, pool))

  app.notFound((c) => c.json({ error: 'not found' }, 404))

  app.onError((error, c) => {
    if (error instanceof ZodError) return c.json({ error: error.issues }, 400)
    if (error instanceof SyntaxError) return c.json({ error: 'invalid JSON' }, 400)
    if (error instanceof HTTPException) return c.json({ error: error.message }, error.status)

    console.error(error)

    return c.json({ error: 'internal' }, 500)
  })

  return app
}
