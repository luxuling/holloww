import { Hono } from 'hono'
import { bodyLimit } from 'hono/body-limit'
import { HTTPException } from 'hono/http-exception'
import type { Pool } from 'pg'
import { ZodError } from 'zod'

import { requireUser } from './middleware/require-user.ts'
import { createPagesRoute } from './routes/pages.ts'
import { createSourcesRoute } from './routes/sources.ts'
import { createSyncRoute } from './routes/sync.ts'
import type { Auth } from './services/auth.ts'
import { StorageFullError } from './services/sync.ts'
import type { Source } from './types/source.ts'
import { logError } from './utils/log-error.ts'
import { SourceError } from './utils/source-error.ts'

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

const MAX_AUTH_BODY_BYTES = 10 * 1024

const sourceErrorStatus = { 'not-found': 404, changed: 502, unavailable: 503 } as const

interface AppOptions {
  auth: Auth
  pool: Pool
  sources: Source[]
  contactEmail: string
}

export const createApp = ({ auth, pool, sources, contactEmail }: AppOptions) => {
  const app = new Hono()

  app.get('/health', (c) => c.json({ ok: true }))

  app.all('/auth/*', bodyLimit({ maxSize: MAX_AUTH_BODY_BYTES }), (c) =>
    authEndpoints.includes(`${c.req.method} ${c.req.path}`) ? auth.handler(c.req.raw) : c.notFound(),
  )

  app.get('/me', requireUser(auth), (c) => c.json({ id: c.get('userId') }))

  app.route('/', createPagesRoute(contactEmail))
  app.route('/', createSyncRoute(auth, pool))
  app.route('/', createSourcesRoute(auth, sources))

  app.notFound((c) => c.json({ error: 'not found' }, 404))

  app.onError((error, c) => {
    if (error instanceof ZodError) return c.json({ error: error.issues }, 400)
    if (error instanceof SyntaxError) return c.json({ error: 'invalid JSON' }, 400)
    if (error instanceof HTTPException) return c.json({ error: error.message }, error.status)

    if (error instanceof StorageFullError) return c.json({ error: 'storage-full' }, 409)

    if (error instanceof SourceError) {
      if (error.kind !== 'not-found') logError('source request failed', error)

      return c.json({ error: error.kind, source: error.sourceId }, sourceErrorStatus[error.kind])
    }

    logError(`${c.req.method} ${c.req.path.split('/')[1]} failed`, error)

    return c.json({ error: 'internal' }, 500)
  })

  return app
}
