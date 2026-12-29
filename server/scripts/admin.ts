import { pool } from '../src/db.ts'
import { blockUser, isSignupOpen, setSignupOpen, unblockUser } from '../src/services/moderation.ts'

const usage = `usage:
  admin.ts signup             show whether signup is open
  admin.ts signup open|close
  admin.ts block <email>      also signs the user out everywhere
  admin.ts unblock <email>`

const run = async ([command, value]: string[]) => {
  if (command === 'signup' && value === undefined) return `signup is ${(await isSignupOpen(pool)) ? 'open' : 'closed'}`
  if (command === 'signup' && (value === 'open' || value === 'close')) {
    await setSignupOpen(pool, value === 'open')
    return `signup is now ${value === 'open' ? 'open' : 'closed'}`
  }
  if (command === 'block' && value) {
    await blockUser(pool, value)
    return 'blocked and signed out'
  }
  if (command === 'unblock' && value) {
    await unblockUser(pool, value)
    return 'unblocked'
  }

  throw new Error(usage)
}

try {
  console.log(await run(process.argv.slice(2)))
} catch (error) {
  console.error(error instanceof Error ? error.message : error)
  process.exitCode = 1
} finally {
  await pool.end()
}
