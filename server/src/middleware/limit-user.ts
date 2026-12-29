import { createMiddleware } from 'hono/factory'

import { createLimiter } from '../utils/limiter.ts'

interface UserLimits {
  perMinute: number
  atOnce: number
}

export const limitUser = ({ perMinute, atOnce }: UserLimits) => {
  const limiter = createLimiter({ max: perMinute, seconds: 60 })
  const running = new Map<string, number>()

  const change = (userId: string, by: number) => {
    const count = (running.get(userId) ?? 0) + by
    if (count === 0) running.delete(userId)
    else running.set(userId, count)
  }

  return createMiddleware<{ Variables: { userId: string } }>(async (c, next) => {
    const userId = c.get('userId')
    if ((running.get(userId) ?? 0) >= atOnce || !limiter.take(userId)) {
      return c.json({ error: 'too-many-requests' }, 429)
    }

    change(userId, 1)
    try {
      await next()
    } finally {
      change(userId, -1)
    }
  })
}
