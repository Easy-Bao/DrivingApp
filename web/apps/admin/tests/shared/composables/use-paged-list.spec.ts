import { defineComponent, ref } from 'vue'
import { describe, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import type { ListPagePayload, ListPageRequest } from '@/core/http/list-query'
import { LOAD_MORE_ERROR, usePagedList, type PagedList } from '@/shared'
import { waitForSearch } from '../../support/wait-for-search'

interface Row {
  id: number
}

function pagedServer(total: number, pageSize: number) {
  const requests: ListPageRequest[] = []
  const rows = Array.from({ length: total }, (_, index) => ({ id: total - index }))
  const fetchPage = vi.fn(async (request: ListPageRequest): Promise<ListPagePayload<Row>> => {
    requests.push(request)
    const matches = request.search
      ? rows.filter((row) => String(row.id).includes(request.search!))
      : rows
    const start = request.cursor
      ? matches.findIndex((row) => String(row.id) === request.cursor) + 1
      : 0
    const items = matches.slice(start, start + pageSize)
    const hasMore = start + pageSize < matches.length
    return {
      items,
      has_more: hasMore,
      next_cursor: hasMore ? String(items[items.length - 1]!.id) : '',
    }
  })
  return { fetchPage, requests }
}

function mountList(
  fetchPage: (request: ListPageRequest) => Promise<ListPagePayload<Row>>,
  view = ref('all'),
) {
  const search = ref('')
  let list!: PagedList<Row>
  const wrapper = mount(
    defineComponent({
      setup() {
        list = usePagedList(fetchPage, {
          sharedKey: 'rows-test',
          idOf: (row) => row.id,
          search,
          deps: [view],
        })
        return {}
      },
      template: '<div />',
    }),
  )
  return { wrapper, search, list: () => list }
}

describe('usePagedList', () => {
  it('appends older pages and starts over when the search changes', async () => {
    const server = pagedServer(5, 2)
    const { wrapper, search, list } = mountList(server.fetchPage)
    await flushPromises()
    expect(list().items.value.map((row) => row.id)).toEqual([5, 4])
    expect(list().canLoadMore.value).toBe(true)

    await list().loadMore()
    await list().loadMore()
    expect(list().items.value.map((row) => row.id)).toEqual([5, 4, 3, 2, 1])
    expect(list().canLoadMore.value).toBe(false)
    expect(list().hasMore.value).toBe(false)

    search.value = ' 3 '
    await waitForSearch()
    expect(server.requests[server.requests.length - 1]).toEqual({ search: '3' })
    expect(list().items.value.map((row) => row.id)).toEqual([3])
    wrapper.unmount()
  })

  it('reloads every loaded page on refresh and reports a failed page', async () => {
    const server = pagedServer(4, 2)
    const { wrapper, list } = mountList(server.fetchPage)
    await flushPromises()
    await list().loadMore()
    server.requests.length = 0

    await list().refresh()
    expect(server.requests).toEqual([{ search: '' }, { cursor: '3', search: '' }])
    expect(list().items.value.map((row) => row.id)).toEqual([4, 3, 2, 1])

    const failing = pagedServer(4, 2)
    const second = mountList(async (request) => {
      if (request.cursor) throw new TypeError('Failed to fetch')
      return failing.fetchPage(request)
    })
    await flushPromises()
    await second.list().loadMore()
    expect(second.list().loadMoreError.value).toBe(LOAD_MORE_ERROR)
    expect(second.list().items.value.map((row) => row.id)).toEqual([4, 3])
    second.wrapper.unmount()
    wrapper.unmount()
  })

  it('drops an older page that arrives after the search changed', async () => {
    const server = pagedServer(4, 2)
    let releaseOlderPage!: () => void
    const { wrapper, search, list } = mountList(async (request) => {
      if (request.cursor) await new Promise<void>((resolve) => (releaseOlderPage = resolve))
      return server.fetchPage(request)
    })
    await flushPromises()
    const pending = list().loadMore()
    search.value = '1'
    await waitForSearch()
    releaseOlderPage()
    await pending
    expect(list().items.value.map((row) => row.id)).toEqual([1])
    expect(list().loadingMore.value).toBe(false)
    wrapper.unmount()
  })

  it('starts over when another dependency changes', async () => {
    const server = pagedServer(4, 2)
    const view = ref('all')
    const { wrapper, list } = mountList(server.fetchPage, view)
    await flushPromises()
    await list().loadMore()
    expect(list().items.value).toHaveLength(4)

    view.value = 'admins'
    await flushPromises()
    expect(list().items.value.map((row) => row.id)).toEqual([4, 3])
    expect(list().canLoadMore.value).toBe(true)
    wrapper.unmount()
  })

  it('does not report a search while the same rows refresh in the background', async () => {
    const server = pagedServer(2, 2)
    let release: (() => void) | null = null
    let holdNext = false
    const { wrapper, search, list } = mountList(async (request) => {
      if (holdNext) await new Promise<void>((resolve) => (release = resolve))
      return server.fetchPage(request)
    })
    await flushPromises()

    holdNext = true
    const background = list().firstPage.refresh()
    await flushPromises()
    expect(list().loading.value).toBe(true)
    expect(list().searching.value).toBe(false)
    release!()
    await background

    search.value = '1'
    expect(list().searching.value).toBe(true)
    await waitForSearch()
    release!()
    await flushPromises()
    expect(list().searching.value).toBe(false)
    expect(list().items.value.map((row) => row.id)).toEqual([1])
    wrapper.unmount()
  })
})
