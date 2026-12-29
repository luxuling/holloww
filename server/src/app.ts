import { Hono } from 'hono'
import { ZodError } from 'zod'

import { UnauthorizedError } from './auth.ts'
import { syncRoute } from './routes/sync.ts'

export const app = new Hono()

app.get('/health', (c) => c.json({ ok: true }))
app.route('/', syncRoute)

app.onError((err, c) => {
  if (err instanceof UnauthorizedError) return c.json({ error: 'unauthorized' }, 401)
  if (err instanceof ZodError) return c.json({ error: err.issues }, 400)

  return c.json({ error: 'internal' }, 500)
})
