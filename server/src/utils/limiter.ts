const MAX_KEYS = 100_000

interface Window {
  count: number
  endsAt: number
}

export const createLimiter = ({ max, seconds }: { max: number; seconds: number }) => {
  // Ordered by end time, because every window lasts equally long and a new one goes to the end.
  const windows = new Map<string, Window>()

  const removeEnded = (now: number) => {
    for (const [key, window] of windows) {
      if (window.endsAt > now && windows.size < MAX_KEYS) break
      windows.delete(key)
    }
  }

  const take = (key: string) => {
    const now = Date.now()
    removeEnded(now)

    const window = windows.get(key) ?? { count: 0, endsAt: now + seconds * 1000 }
    window.count++
    windows.set(key, window)

    return window.count <= max
  }

  return { take, reset: (key: string) => windows.delete(key) }
}
