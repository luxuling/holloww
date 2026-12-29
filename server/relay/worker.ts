interface Env {
  RELAY_TOKEN: string
  ALLOWED_ORIGINS: string[]
}

const encoder = new TextEncoder()

const hash = (text: string) => crypto.subtle.digest('SHA-256', encoder.encode(text))

// Compares hashes, so the time taken says nothing about the token.
const isToken = async (given: string, expected: string) => {
  const [a, b] = await Promise.all([hash(given), hash(expected)])
  const left = new Uint8Array(a)
  const right = new Uint8Array(b)

  return left.reduce((difference, byte, index) => difference | (byte ^ (right[index] ?? 0)), 0) === 0
}

const refuse = (status: number) => new Response(null, { status })

const copyHeaders = (from: Headers, names: string[]) => {
  const headers = new Headers()
  for (const name of names) {
    const value = from.get(name)
    if (value) headers.set(name, value)
  }

  return headers
}

export default {
  async fetch(request: Request, env: Env) {
    if (!env.RELAY_TOKEN || !(await isToken(request.headers.get('X-Relay-Token') ?? '', env.RELAY_TOKEN))) {
      return refuse(403)
    }

    const target = URL.parse(request.headers.get('X-Relay-Url') ?? '')
    if (!target || !env.ALLOWED_ORIGINS.includes(target.origin)) return refuse(403)
    if (request.method !== 'GET' && request.method !== 'POST') return refuse(405)

    // Only these headers go on. The others describe the caller, and this relay exists to hide it.
    const response = await fetch(target, {
      method: request.method,
      headers: copyHeaders(request.headers, ['User-Agent', 'Content-Type']),
      body: request.method === 'POST' ? await request.arrayBuffer() : null,
      redirect: 'manual',
    })

    const headers = copyHeaders(response.headers, ['Content-Type', 'Location'])
    headers.set('X-Relayed', '1')

    return new Response(response.body, { status: response.status, headers })
  },
}
