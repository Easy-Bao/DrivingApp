import { ref } from 'vue'
import { describe, expect, it } from 'vitest'
import { useDataTable } from '@/shared/table/use-data-table'

describe('useDataTable', () => {
  it('paginates rows, resets or clamps page when dataset shrinks, and guards invalid page sizes', async () => {
    const rows = ref(Array.from({ length: 12 }, (_, index) => ({ id: index + 1 })))
    const table = useDataTable(rows, { initialPageSize: 5 })

    expect(table.totalPages.value).toBe(3)
    expect(table.paginatedItems.value.map((r) => r.id)).toEqual([1, 2, 3, 4, 5])

    table.setPage(3)
    expect(table.currentPage.value).toBe(3)
    expect(table.paginatedItems.value.map((r) => r.id)).toEqual([11, 12])

    rows.value = [{ id: 1 }, { id: 2 }]
    expect(table.totalPages.value).toBe(1)
    expect(table.paginatedItems.value.map((r) => r.id)).toEqual([1, 2])

    table.setItemsPerPage(0)
    expect(table.itemsPerPage.value).toBe(1)
  })

  it('cycles a column through ascending, descending, and source order with stable ties', () => {
    const rows = ref([
      { id: 'D-10', name: 'carla', trips: 40 },
      { id: 'D-2', name: 'Ana', trips: 90 },
      { id: 'D-1', name: 'ben', trips: 40 },
    ])
    const table = useDataTable(rows, {
      initialPageSize: 2,
      sortAccessors: { name: (row) => row.name, trips: (row) => row.trips, id: (row) => row.id },
    })
    table.setPage(2)

    table.toggleSort('trips')
    expect(table.getSortDirection('trips')).toBe('asc')
    expect(table.currentPage.value).toBe(1)
    expect(table.paginatedItems.value.map((row) => row.id)).toEqual(['D-10', 'D-1'])

    table.toggleSort('trips')
    expect(table.getSortDirection('trips')).toBe('desc')
    expect(table.paginatedItems.value.map((row) => row.id)).toEqual(['D-2', 'D-10'])

    table.toggleSort('trips')
    expect(table.getSortDirection('trips')).toBeNull()
    expect(table.paginatedItems.value.map((row) => row.id)).toEqual(['D-10', 'D-2'])

    table.toggleSort('name')
    expect(table.getSortDirection('trips')).toBeNull()
    expect(table.paginatedItems.value.map((row) => row.name)).toEqual(['Ana', 'ben'])

    table.toggleSort('id')
    expect(table.paginatedItems.value.map((row) => row.id)).toEqual(['D-1', 'D-2'])
  })

  it('keeps missing values last in both directions and ignores unknown sort keys', () => {
    const rows = ref([
      { id: 1, driver: null as string | null },
      { id: 2, driver: 'Zed' },
      { id: 3, driver: 'Abe' },
    ])
    const table = useDataTable(rows, {
      sortAccessors: { driver: (row) => row.driver },
      initialSort: { key: 'driver', direction: 'desc' },
    })
    expect(table.paginatedItems.value.map((row) => row.id)).toEqual([2, 3, 1])

    table.toggleSort('driver')
    expect(table.paginatedItems.value.map((row) => row.id)).toEqual([1, 2, 3])

    table.toggleSort('driver')
    expect(table.paginatedItems.value.map((row) => row.id)).toEqual([3, 2, 1])

    table.toggleSort('unknown')
    expect(table.sortState.value).toEqual({ key: 'driver', direction: 'asc' })
  })
})
