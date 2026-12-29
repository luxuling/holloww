import { betterAuth } from 'better-auth'
import { APIError, createAuthMiddleware } from 'better-auth/api'
import { hashPassword, verifyPassword } from 'better-auth/crypto'
import { bearer, emailOTP } from 'better-auth/plugins'
import type { Pool } from 'pg'
import { z } from 'zod'

import { createLimiter } from '../utils/limiter.ts'
import { describeForLog, logError } from '../utils/log-error.ts'
import { createQueue } from '../utils/queue.ts'
import type { SendEmail } from './email.ts'
import { isSignupOpen } from './moderation.ts'

const MINUTE = 60
const HOUR = 60 * MINUTE
const DAY = 24 * HOUR
const CODE_MINUTES = 10
const CODE_GUESSES = 3
const CODE_EMAILS_PER_HOUR = 50

const paths = {
  signUp: '/sign-up/email',
  signIn: '/sign-in/email',
  requestCode: '/email-otp/request-password-reset',
  setPassword: '/email-otp/reset-password',
  deleteUser: '/delete-user',
}

interface AuthOptions {
  pool: Pool
  secret: string
  publicUrl: string
  sendEmail: SendEmail
}

export type Auth = ReturnType<typeof createAuth>

const bodySchema = z.object({ email: z.string().max(254).toLowerCase() })

const getEmail = (body: unknown) => {
  const parsed = bodySchema.safeParse(body)
  if (!parsed.success) throw new APIError('BAD_REQUEST', { code: 'VALIDATION_ERROR', message: 'Invalid email' })

  return parsed.data.email
}

const tooManyRequests = () =>
  new APIError('TOO_MANY_REQUESTS', { message: 'Too many requests. Please try again later.' })

// These count by the email in the request, whether or not it has an account, so they reveal nothing.
const createAccountLimits = () => {
  const signIns = createLimiter({ max: 10, seconds: 15 * MINUTE })
  const codes = createLimiter({ max: 5, seconds: HOUR })
  const guesses = createLimiter({ max: CODE_GUESSES, seconds: CODE_MINUTES * MINUTE })

  const check = (path: string, email: string) => {
    if (path === paths.signIn && !signIns.take(email)) throw tooManyRequests()

    if (path === paths.requestCode) {
      if (!codes.take(email)) throw tooManyRequests()
      guesses.reset(email)
    }

    // Better Auth counts guesses only for real accounts, so this has to answer first, for every email.
    if (path === paths.setPassword && !guesses.take(email)) {
      throw new APIError('FORBIDDEN', { code: 'TOO_MANY_ATTEMPTS', message: 'Too many attempts' })
    }
  }

  return { check, clearSignIns: signIns.reset }
}

// NOTE: signup finishes with the emailed-code password reset, never with plain email verification.
// Otherwise someone could sign up with another person's email and keep a working password once they verify it.
export const createAuth = ({ pool, secret, publicUrl, sendEmail }: AuthOptions) => {
  const accountLimits = createAccountLimits()
  const codeEmails = createLimiter({ max: CODE_EMAILS_PER_HOUR, seconds: HOUR })

  // Each hash takes about 32 MB, so a burst of sign-ins would otherwise use up the container's memory.
  const hashInTurn = createQueue({
    atOnce: 2,
    maxWaiting: 100,
    createFullError: () => new APIError('SERVICE_UNAVAILABLE', { message: 'The server is busy' }),
  })

  return betterAuth({
    appName: 'holloww',
    basePath: '/auth',
    baseURL: publicUrl,
    database: pool,
    secret,
    logger: {
      level: 'warn',
      log: (level, message, ...details) => console.error(`auth ${level}: ${message}`, ...details.map(describeForLog)),
    },
    // Better Auth would print unexpected errors itself, with emails in them. Thrown, they reach our own error handler.
    onAPIError: { throw: true },
    emailAndPassword: {
      enabled: true,
      requireEmailVerification: true,
      revokeSessionsOnPasswordReset: true,
      password: {
        hash: (password) => hashInTurn(() => hashPassword(password)),
        verify: (input) => hashInTurn(() => verifyPassword(input)),
      },
    },
    user: {
      deleteUser: { enabled: true },
      additionalFields: { blocked: { type: 'boolean', required: false, defaultValue: false, input: false } },
    },
    session: { expiresIn: 60 * DAY, updateAge: DAY },
    rateLimit: {
      enabled: true,
      customRules: {
        [paths.signUp]: { window: HOUR, max: 10 },
        [paths.signIn]: { window: MINUTE, max: 10 },
        [paths.requestCode]: { window: 10 * MINUTE, max: 10 },
        [paths.setPassword]: { window: 10 * MINUTE, max: 20 },
        [paths.deleteUser]: { window: 10 * MINUTE, max: 5 },
      },
    },
    // Cloudflare overwrites this header, so clients cannot fake it to escape the rate limit.
    advanced: { ipAddress: { ipAddressHeaders: ['cf-connecting-ip'] } },
    hooks: {
      before: createAuthMiddleware(async (ctx) => {
        if (ctx.path === paths.signUp && !(await isSignupOpen(pool))) {
          throw new APIError('BAD_REQUEST', {
            code: 'EMAIL_PASSWORD_SIGN_UP_DISABLED',
            message: 'Email and password sign up is not enabled',
          })
        }

        if ([paths.signIn, paths.requestCode, paths.setPassword].includes(ctx.path)) {
          accountLimits.check(ctx.path, getEmail(ctx.body))
        }
      }),
      after: createAuthMiddleware(async (ctx) => {
        const { returned } = ctx.context
        const failed = returned instanceof APIError

        // The owner of the inbox can always get back in, even while someone else is guessing the password.
        if ([paths.signIn, paths.setPassword].includes(ctx.path) && !failed) {
          accountLimits.clearSignIns(getEmail(ctx.body))
        }

        // Only a real account can have an expired code, so say the same as for a wrong one.
        if (failed && returned.body?.code === 'OTP_EXPIRED') {
          throw new APIError('BAD_REQUEST', { code: 'INVALID_OTP', message: 'Invalid OTP' })
        }
      }),
    },
    databaseHooks: {
      session: {
        create: {
          before: async ({ userId }) => {
            const { rowCount } = await pool.query('select 1 from "user" where id = $1 and blocked', [userId])
            if (rowCount) throw new APIError('FORBIDDEN', { code: 'ACCOUNT_BLOCKED', message: 'Account is blocked' })
          },
        },
      },
    },
    plugins: [
      bearer({ requireSignature: true }),
      emailOTP({
        disableSignUp: true,
        expiresIn: CODE_MINUTES * MINUTE,
        allowedAttempts: CODE_GUESSES,
        storeOTP: 'hashed',
        sendVerificationOTP: async ({ email, otp, type }) => {
          if (type !== 'forget-password') return
          if (!codeEmails.take('all')) {
            console.error('code email not sent: hourly limit reached')
            return
          }

          const text = `Enter this code in holloww to set your password:\n\n${otp}\n\nIt expires in ${CODE_MINUTES} minutes. If you did not ask for it, ignore this email.`

          // Not awaited, so response time does not reveal whether an account exists.
          sendEmail({ to: email, subject: 'Your holloww code', text }).catch((error: unknown) =>
            logError('could not send code email', error),
          )
        },
      }),
    ],
  })
}
