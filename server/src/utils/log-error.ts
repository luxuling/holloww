import { DatabaseError } from 'pg'

import { SourceError } from './source-error.ts'

// Database errors carry the failing row and source errors the requested address, which would log what people read.
export const describeForLog = (error: unknown) => {
  if (error instanceof DatabaseError) {
    return `database error ${error.code} in ${error.table ?? 'unknown table'}, constraint ${error.constraint ?? 'none'}`
  }
  if (error instanceof SourceError) return `source ${error.sourceId} ${error.kind}: ${error.reason}`
  if (error instanceof Error) return error.stack ?? error.message

  return `unexpected ${typeof error} was thrown`
}

export const logError = (context: string, error: unknown) => console.error(`${context}: ${describeForLog(error)}`)
