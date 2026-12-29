import { expect, test } from 'bun:test'
import { z } from 'zod'

import { createSiteClient } from '../../src/utils/site-client.ts'
import { answerFetchWith } from '../sources/fixtures.ts'

const createClient = (requestsPerSecond = 1000) =>
  createSiteClient({ sourceId: 'test', baseUrl: 'https://site.test', requestsPerSecond })

const redirectTo = (location: string) => () => new Response(null, { status: 302, headers: { location } })

test.each([
  [404, 'not-found'],
  [403, 'unavailable'],
  [500, 'unavailable'],
])('maps status %i to %s', async (status, kind) => {
  const failed = answerFetchWith(() => new Response('', { status }), () => createClient().getText('/x'))

  await expect(failed).rejects.toMatchObject({ sourceId: 'test', kind })
})

test('refuses a redirect to another host and names it', async () => {
  const failed = answerFetchWith(redirectTo('http://127.0.0.1:5432/'), () => createClient().getText('/x'))

  await expect(failed).rejects.toMatchObject({ kind: 'changed', message: expect.stringContaining('127.0.0.1') })
})

test('stops a redirect loop', async () => {
  const failed = answerFetchWith(redirectTo('/x'), () => createClient().getText('/x'))

  await expect(failed).rejects.toMatchObject({ kind: 'changed' })
})

test('reports JSON with an unexpected shape as a changed site', async () => {
  const failed = answerFetchWith(
    () => Response.json({ other: 1 }),
    () => createClient().getJson('/x', z.object({ items: z.array(z.string()) })),
  )

  await expect(failed).rejects.toMatchObject({ kind: 'changed' })
})

test('spaces out requests', async () => {
  const client = createClient(20)
  const start = performance.now()

  await answerFetchWith(
    () => new Response('ok'),
    () => Promise.all([client.getText('/a'), client.getText('/b'), client.getText('/c')]),
  )

  expect(performance.now() - start).toBeGreaterThan(90)
})

test('stops reading a response that is too large', async () => {
  const failed = answerFetchWith(
    () => new Response('x'.repeat(33 * 1024 * 1024)),
    () => createClient().getText('/x'),
  )

  await expect(failed).rejects.toMatchObject({ kind: 'changed', reason: 'response is too large' })
})
