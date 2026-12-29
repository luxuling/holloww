import { SignJWT, jwtVerify } from 'jose'

import { env } from './env.ts'

const key = new TextEncoder().encode(env.JWT_SECRET)

export class UnauthorizedError extends Error {}

// NOTE: self-issued HS256 tokens for now; swap verify() for a managed
// provider's JWKS when auth moves to Supabase/Clerk/Firebase.
export const signToken = (userId: string) =>
  new SignJWT({ sub: userId })
    .setProtectedHeader({ alg: 'HS256' })
    .setIssuedAt()
    .setExpirationTime('30d')
    .sign(key)

export const userIdFromToken = async (token: string) => {
  const { payload } = await jwtVerify(token, key)
  if (!payload.sub) throw new UnauthorizedError('no subject')

  return payload.sub
}

export const userIdFromHeader = async (header: string | undefined) => {
  const token = header?.replace(/^Bearer /, '')
  if (!token) throw new UnauthorizedError('missing token')

  return userIdFromToken(token)
}
