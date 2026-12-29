import { expect, test } from 'bun:test'

const start = (extra: Record<string, string>) =>
  Bun.spawnSync([process.execPath, '--no-env-file', '-e', `await import('${import.meta.dir}/../src/env.ts')`], {
    env: {
      NODE_ENV: 'production',
      DATABASE_URL: 'postgres://u:p@localhost/d',
      AUTH_SECRET: 'x'.repeat(32),
      PUBLIC_URL: 'https://api.example.com',
      RESEND_API_KEY: 'key',
      EMAIL_FROM: 'a@example.com',
      CONTACT_EMAIL: 'a@example.com',
      ...extra,
    },
  })

test('production does not start without the relay, so it cannot contact sites directly', () => {
  const relay = { SOURCE_RELAY_URL: 'https://relay.example.com', SOURCE_RELAY_TOKEN: 'x'.repeat(32) }

  expect(start(relay).exitCode).toBe(0)
  expect(start({}).stderr.toString()).toContain('SOURCE_RELAY_URL is required')
  expect(start({ SOURCE_RELAY_URL: relay.SOURCE_RELAY_URL }).exitCode).not.toBe(0)
})
