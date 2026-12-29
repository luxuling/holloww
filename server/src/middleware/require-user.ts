import { createMiddleware } from 'hono/factory'

import type { Auth } from '../services/auth.ts'

export const requireUser = (auth: Auth) =>
  createMiddleware<{ Variables: { userId: string } }>(async (c, next) => {
    const session = await auth.api.getSession({ headers: c.req.raw.headers })
    if (!session?.user.emailVerified || session.user.blocked) return c.json({ error: 'unauthorized' }, 401)

    c.set('userId', session.user.id)
    await next()
  })
