import { neon } from '@neondatabase/serverless'

import { env } from './env.ts'

export const sql = neon(env.DATABASE_URL)
