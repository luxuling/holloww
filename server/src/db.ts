import { Pool } from 'pg'

import { env } from './env.ts'

export const pool = new Pool({ connectionString: env.DATABASE_URL, max: 10 })

// An idle connection dropped by the server emits here, and without a listener that ends the process.
pool.on('error', (error) => console.error('idle database connection failed:', error.message))
