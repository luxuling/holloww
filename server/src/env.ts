import { z } from 'zod'

const envSchema = z
  .object({
    NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
    DATABASE_URL: z.url(),
    AUTH_SECRET: z.string().min(32),
    PUBLIC_URL: z.url(),
    RESEND_API_KEY: z.string().min(1).optional(),
    EMAIL_FROM: z.string().min(1).optional(),
    CONTACT_EMAIL: z.email().optional(),
    PORT: z.coerce.number().int().default(8787),
  })
  .refine((env) => env.NODE_ENV !== 'production' || (env.RESEND_API_KEY && env.EMAIL_FROM && env.CONTACT_EMAIL), {
    message: 'RESEND_API_KEY, EMAIL_FROM and CONTACT_EMAIL are required in production',
  })

export const env = envSchema.parse(process.env)
