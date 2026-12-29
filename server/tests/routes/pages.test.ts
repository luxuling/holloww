import { expect, test } from 'bun:test'

import { createTestApp } from '../helpers/test-app.ts'

test.each(['/privacy', '/terms', '/contact'])('%s is public, shows the contact address and allows no scripts', async (path) => {
  const res = await createTestApp().app.request(path)

  expect(res.status).toBe(200)
  expect(await res.text()).toContain('mailto:contact@example.com')
  expect(res.headers.get('content-security-policy')).toContain("default-src 'none'")
})
