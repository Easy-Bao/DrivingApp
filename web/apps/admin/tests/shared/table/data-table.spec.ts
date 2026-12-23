import { describe, expect, it } from 'vitest'
import { mount } from '@vue/test-utils'
import { DataTable, StatTile } from '@/shared'

describe('DataTable', () => {
  it('passes attributes to the table and keeps its rows', () => {
    const wrapper = mount(DataTable, {
      attrs: { 'aria-busy': 'true' },
      slots: { default: '<tbody><tr><td data-label="Rider">Ana Cruz</td></tr></tbody>' },
    })
    expect(wrapper.find('table').attributes('aria-busy')).toBe('true')
    expect(wrapper.attributes('data-fold')).toBe('wide')
    expect(wrapper.find('td').attributes('data-label')).toBe('Rider')
  })

  it('folds later when it has few columns', () => {
    expect(mount(DataTable, { props: { fold: 'compact' } }).attributes('data-fold')).toBe('compact')
  })
})

describe('StatTile', () => {
  it('shows the label, value and detail', () => {
    const wrapper = mount(StatTile, {
      props: { label: 'Rides underway', value: 6 },
      slots: { default: '2 free' },
    })
    expect(wrapper.text()).toBe('Rides underway62 free')
  })
})
