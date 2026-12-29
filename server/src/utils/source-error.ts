export type SourceErrorKind = 'not-found' | 'unavailable' | 'changed'

export class SourceError extends Error {
  readonly sourceId: string
  readonly kind: SourceErrorKind

  constructor(sourceId: string, kind: SourceErrorKind, message: string, options?: ErrorOptions) {
    super(`${sourceId}: ${message}`, options)
    this.sourceId = sourceId
    this.kind = kind
  }
}
