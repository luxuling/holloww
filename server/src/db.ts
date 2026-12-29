import { Pool, types } from 'pg'

import { env } from './env.ts'

// Postgres bigint arrives as text by default. Ours are timestamps and counters, which fit in a number.
types.setTypeParser(types.builtins.INT8, Number)

export const pool = new Pool({ connectionString: env.DATABASE_URL, max: 10 })

// An idle connection dropped by the server emits here, and without a listener that ends the process.
pool.on('error', (error) => console.error('idle database connection failed:', error.message))
