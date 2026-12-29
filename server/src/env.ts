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
    SOURCE_RELAY_URL: z.url({ protocol: /^https$/ }).optional(),
    SOURCE_RELAY_TOKEN: z.string().min(32).optional(),
    PORT: z.coerce.number().int().default(8787),
  })
  .refine((env) => env.NODE_ENV !== 'production' || (env.RESEND_API_KEY && env.EMAIL_FROM && env.CONTACT_EMAIL), {
    message: 'RESEND_API_KEY, EMAIL_FROM and CONTACT_EMAIL are required in production',
  })
  // Without the relay, the manga sites would see the address of the server itself.
  .refine((env) => env.NODE_ENV !== 'production' || env.SOURCE_RELAY_URL, {
    message: 'SOURCE_RELAY_URL is required in production',
  })
  .refine((env) => Boolean(env.SOURCE_RELAY_URL) === Boolean(env.SOURCE_RELAY_TOKEN), {
    message: 'SOURCE_RELAY_URL and SOURCE_RELAY_TOKEN belong together',
  })

export const env = envSchema.parse(process.env)
