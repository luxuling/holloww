export interface Email {
  to: string
  subject: string
  text: string
}

export type SendEmail = (email: Email) => Promise<void>

interface ResendOptions {
  apiKey: string
  from: string
}

export const printEmail: SendEmail = async ({ to, subject, text }) => {
  console.log(`[email not sent] to ${to}: ${subject}\n${text}`)
}

export const createResendSender =
  ({ apiKey, from }: ResendOptions): SendEmail =>
  async (email) => {
    const res = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: { Authorization: `Bearer ${apiKey}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({ from, ...email }),
      signal: AbortSignal.timeout(10_000),
    })

    if (!res.ok) {
      const reason = (await res.text()).replaceAll(/[^\s"'<>()]+@[^\s"'<>()]+/g, '[address]')
      throw new Error(`email provider returned ${res.status}: ${reason}`)
    }
  }
