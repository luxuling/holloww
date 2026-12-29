import { expect, test } from 'bun:test'

import { createResendSender } from '../../src/services/email.ts'
import { answerFetchWith } from '../sources/fixtures.ts'

const send = createResendSender({ apiKey: 'key', from: 'holloww <noreply@example.com>' })
const email = { to: 'reader@example.com', subject: 'Hi', text: 'Hello' }

test('accepts a successful response', async () => {
  await answerFetchWith(() => Response.json({ id: '1' }), () => send(email))
})

test('throws the reason when the provider refuses', async () => {
  const failed = answerFetchWith(() => new Response('domain not verified', { status: 403 }), () => send(email))

  await expect(failed).rejects.toThrow('403: domain not verified')
})
