interface Entry {
  json: string
  expiresAt: number
}

export type JsonCache = ReturnType<typeof createJsonCache>

export const createJsonCache = ({ maxLength }: { maxLength: number }) => {
  const entries = new Map<string, Entry>()
  const loading = new Map<string, Promise<string>>()
  let length = 0

  const remove = (key: string) => {
    length -= entries.get(key)?.json.length ?? 0
    entries.delete(key)
  }

  const store = (key: string, entry: Entry) => {
    remove(key)
    if (entry.json.length > maxLength) return

    entries.set(key, entry)
    length += entry.json.length

    for (const oldest of entries.keys()) {
      if (length <= maxLength) break
      remove(oldest)
    }
  }

  const load = async (key: string, seconds: number, read: () => Promise<unknown>) => {
    const json = JSON.stringify(await read())
    store(key, { json, expiresAt: Date.now() + seconds * 1000 })

    return json
  }

  const get = (key: string, seconds: number, read: () => Promise<unknown>) => {
    const entry = entries.get(key)
    if (entry && entry.expiresAt > Date.now()) return Promise.resolve(entry.json)

    const current = loading.get(key)
    if (current) return current

    const started = load(key, seconds, read).finally(() => loading.delete(key))
    loading.set(key, started)

    return started
  }

  return { get }
}
