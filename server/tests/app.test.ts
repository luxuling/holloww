import { expect, test } from 'bun:test'

import { app } from '../src/app.ts'

test('health answers without auth', async () => {
  const res = await app.request('/health')

  expect(res.status).toBe(200)
  expect(await res.json()).toEqual({ ok: true })
})

test('sync without a token returns 401', async () => {
  const res = await app.request('/sync', { method: 'POST' })

  expect(res.status).toBe(401)
})
