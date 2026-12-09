import { describe, expect, it } from 'vitest'
import { mount } from '@vue/test-utils'
import SortableHeader from '@/shared/table/SortableHeader.vue'

function mountHeader(direction: 'asc' | 'desc' | null) {
  const row = document.createElement('tr')
  return mount(SortableHeader, {
    props: { label: 'Wallet', direction },
    attachTo: row,
    global: { stubs: { Icon: { template: '<span />' } } },
  })
}

describe('SortableHeader', () => {
  it('reports its sort state through aria-sort', () => {
    expect(mountHeader(null).find('th').attributes('aria-sort')).toBe('none')
    expect(mountHeader('asc').find('th').attributes('aria-sort')).toBe('ascending')
    expect(mountHeader('desc').find('th').attributes('aria-sort')).toBe('descending')
  })

  it('emits sort when the header button is pressed', async () => {
    const wrapper = mountHeader(null)
    await wrapper.find('button').trigger('click')
    expect(wrapper.find('button').text()).toBe('Wallet')
    expect(wrapper.emitted('sort')).toHaveLength(1)
  })
})
