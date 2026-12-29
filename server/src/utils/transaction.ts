import type { Pool, PoolClient } from 'pg'

export const withTransaction = async <T>(pool: Pool, run: (client: PoolClient) => Promise<T>) => {
  const client = await pool.connect()

  try {
    await client.query('begin')
    const result = await run(client)
    await client.query('commit')

    return result
  } catch (error) {
    await client.query('rollback')
    throw error
  } finally {
    client.release()
  }
}
