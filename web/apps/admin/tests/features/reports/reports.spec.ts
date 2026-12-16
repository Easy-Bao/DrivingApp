import { describe, expect, it } from 'vitest'
import { formatHourWindow, humanizeKey, percent } from '@/features/reports'

describe('features/reports labels', () => {
  it('formats hours, keys and shares', () => {
    expect(formatHourWindow(0)).toBe('12 AM – 1 AM')
    expect(formatHourWindow(11)).toBe('11 AM – 12 PM')
    expect(formatHourWindow(23)).toBe('11 PM – 12 AM')
    expect(humanizeKey('driver_no_show')).toBe('Driver no show')
    expect(percent(1, 3)).toBe('33%')
    expect(percent(1, 0)).toBe('—')
  })
})
