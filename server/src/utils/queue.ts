interface QueueOptions {
  atOnce: number
  maxWaiting: number
  createFullError: () => Error
}

export const createQueue = ({ atOnce, maxWaiting, createFullError }: QueueOptions) => {
  const waiting: (() => void)[] = []
  let running = 0

  const enter = async () => {
    if (running < atOnce) {
      running++
      return
    }
    if (waiting.length >= maxWaiting) throw createFullError()

    await new Promise<void>((resolve) => waiting.push(resolve))
  }

  // A waiting job takes over the place directly, so nothing can slip in between.
  const leave = () => {
    const next = waiting.shift()
    if (next) next()
    else running--
  }

  return async <T>(job: () => Promise<T>) => {
    await enter()

    try {
      return await job()
    } finally {
      leave()
    }
  }
}
