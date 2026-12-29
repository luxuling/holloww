import { createApp } from './app.ts'
import { pool } from './db.ts'
import { env } from './env.ts'
import { createAuth } from './services/auth.ts'
import { createResendSender, printEmail } from './services/email.ts'
import { removeExpiredData } from './services/moderation.ts'
import { sources } from './sources/index.ts'
import { logError } from './utils/log-error.ts'

const CLEANUP_INTERVAL_MS = 24 * 60 * 60 * 1000

const sendEmail =
  env.RESEND_API_KEY && env.EMAIL_FROM
    ? createResendSender({ apiKey: env.RESEND_API_KEY, from: env.EMAIL_FROM })
    : printEmail

const auth = createAuth({
  pool,
  secret: env.AUTH_SECRET,
  publicUrl: env.PUBLIC_URL,
  sendEmail,
})

const app = createApp({ auth, pool, sources, contactEmail: env.CONTACT_EMAIL ?? 'contact@example.com' })
const server = Bun.serve({ fetch: app.fetch, port: env.PORT })

const cleanUp = () => removeExpiredData(pool).catch((error: unknown) => logError('cleanup failed', error))
void cleanUp()
setInterval(cleanUp, CLEANUP_INTERVAL_MS)

console.log(`holloww server on ${server.url}`)
