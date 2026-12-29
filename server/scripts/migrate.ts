import { pool } from '../src/db.ts'
import { migrate } from '../src/services/migrations.ts'

const applied = await migrate(pool)
await pool.end()

console.log(applied.length > 0 ? `applied ${applied.join(', ')}` : 'database is up to date')
