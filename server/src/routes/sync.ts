import { Hono } from 'hono'
import { bodyLimit } from 'hono/body-limit'
import type { Pool } from 'pg'

import { limitUser } from '../middleware/limit-user.ts'
import { requireUser } from '../middleware/require-user.ts'
import type { Auth } from '../services/auth.ts'
import { sync } from '../services/sync.ts'
import { syncRequestSchema } from '../types/sync.ts'

const MAX_BODY_BYTES = 2 * 1024 * 1024

export const createSyncRoute = (auth: Auth, pool: Pool) =>
  new Hono().post(
    '/sync',
    requireUser(auth),
    limitUser({ perMinute: 120, atOnce: 2 }),
    bodyLimit({ maxSize: MAX_BODY_BYTES }),
    async (c) => {
      const request = syncRequestSchema.parse(await c.req.json())

      return c.json(await sync(pool, c.get('userId'), request))
    },
  )
