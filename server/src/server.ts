import { createApp } from './app.ts'
import { pool } from './db.ts'
import { env } from './env.ts'
import { createAuth } from './services/auth.ts'
import { createResendSender, printEmail } from './services/email.ts'
import { sources } from './sources/index.ts'

const sendEmail =
  env.RESEND_API_KEY && env.EMAIL_FROM
    ? createResendSender({ apiKey: env.RESEND_API_KEY, from: env.EMAIL_FROM })
    : printEmail

const auth = createAuth({
  pool,
  secret: env.AUTH_SECRET,
  publicUrl: env.PUBLIC_URL,
  signupOpen: env.SIGNUP_OPEN,
  sendEmail,
})

const server = Bun.serve({ fetch: createApp(auth, pool, sources).fetch, port: env.PORT })

console.log(`holloww server on ${server.url}, signup ${env.SIGNUP_OPEN ? 'open' : 'closed'}`)
