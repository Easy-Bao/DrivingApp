export function fakeListPage<T>(
  items: T[],
  params: URLSearchParams,
  fieldsOf: (item: T) => string[],
  pageSize = Number.POSITIVE_INFINITY,
) {
  const search = (params.get('q') ?? '').toLowerCase()
  const matches = search
    ? items.filter((item) => fieldsOf(item).some((field) => field.toLowerCase().includes(search)))
    : items
  const start = Number(params.get('cursor') ?? 0)
  const end = start + pageSize
  const hasMore = matches.length > end
  return {
    items: matches.slice(start, end),
    has_more: hasMore,
    next_cursor: hasMore ? String(end) : '',
  }
}
