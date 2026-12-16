export interface ListPagePayload<T> {
  items: T[]
  has_more: boolean
  next_cursor?: string
}

export interface ListPageRequest {
  cursor?: string
  search?: string
}

export function withListQuery(
  path: string,
  request: ListPageRequest = {},
  extra: Record<string, string> = {},
): string {
  const params = new URLSearchParams(extra)
  const search = request.search?.trim()
  if (search) params.set('q', search)
  if (request.cursor) params.set('cursor', request.cursor)
  const query = params.toString()
  return query ? `${path}?${query}` : path
}
