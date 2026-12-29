import { expect, test } from 'bun:test'

import { signToken, UnauthorizedError, userIdFromHeader } from '../src/auth.ts'

test('roundtrips a valid token to its user id', async () => {
  const token = await signToken('user-1')

  expect(await userIdFromHeader(`Bearer ${token}`)).toBe('user-1')
})

test('rejects a missing header', async () => {
  await expect(userIdFromHeader(undefined)).rejects.toBeInstanceOf(UnauthorizedError)
})

test('rejects a tampered token', async () => {
  const token = await signToken('user-1')

  await expect(userIdFromHeader(`Bearer ${token}x`)).rejects.toThrow()
})
