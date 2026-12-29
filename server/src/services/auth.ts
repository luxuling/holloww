import { betterAuth } from 'better-auth'
import { bearer, emailOTP } from 'better-auth/plugins'
import type { Pool } from 'pg'

import type { SendEmail } from './email.ts'

const DAY = 60 * 60 * 24
const CODE_MINUTES = 10

interface AuthOptions {
  pool: Pool
  secret: string
  publicUrl: string
  signupOpen: boolean
  sendEmail: SendEmail
}

export type Auth = ReturnType<typeof createAuth>

// NOTE: signup finishes with the emailed-code password reset, never with plain email verification.
// Otherwise someone could sign up with another person's email and keep a working password once they verify it.
export const createAuth = ({ pool, secret, publicUrl, signupOpen, sendEmail }: AuthOptions) =>
  betterAuth({
    appName: 'holloww',
    basePath: '/auth',
    baseURL: publicUrl,
    database: pool,
    secret,
    emailAndPassword: {
      enabled: true,
      disableSignUp: !signupOpen,
      requireEmailVerification: true,
      revokeSessionsOnPasswordReset: true,
    },
    user: { deleteUser: { enabled: true } },
    session: { expiresIn: 60 * DAY, updateAge: DAY },
    rateLimit: { enabled: true },
    // Cloudflare overwrites this header, so clients cannot fake it to escape the rate limit.
    advanced: { ipAddress: { ipAddressHeaders: ['cf-connecting-ip'] } },
    plugins: [
      bearer({ requireSignature: true }),
      emailOTP({
        disableSignUp: true,
        expiresIn: CODE_MINUTES * 60,
        storeOTP: 'hashed',
        sendVerificationOTP: async ({ email, otp, type }) => {
          if (type !== 'forget-password') return

          const text = `Enter this code in holloww to set your password:\n\n${otp}\n\nIt expires in ${CODE_MINUTES} minutes. If you did not ask for it, ignore this email.`

          // Not awaited, so response time does not reveal whether an account exists.
          sendEmail({ to: email, subject: 'Your holloww code', text }).catch((error: unknown) =>
            console.error('could not send code email:', error),
          )
        },
      }),
    ],
  })
