import { describe, expect, it } from 'vitest'
import {
  buildCommandEntries,
  getCommandShortcutLabel,
  rankCommandEntries,
} from '@/app/command/command-search'
import { navigationGroups, pinnedNavItems } from '@/app/navigation/menu'

describe('command search', () => {
  const entries = buildCommandEntries(pinnedNavItems, navigationGroups)

  it('flattens pinned and grouped navigation items with their group titles', () => {
    expect(entries[0]).toMatchObject({ id: 'overview', group: 'Pinned' })
    expect(entries.find((entry) => entry.id === 'driver-earnings')).toMatchObject({
      label: 'Driver Earnings',
      group: 'Finance',
      path: '/payments/earnings',
    })
  })

  it('ranks label prefix matches ahead of keyword and group matches', () => {
    const ranked = rankCommandEntries(entries, 'sos')
    expect(ranked[0]?.id).toBe('sos-alerts')
  })

  it('matches keywords and requires every query term to match', () => {
    expect(rankCommandEntries(entries, 'kyc').map((entry) => entry.id)).toContain(
      'driver-applications',
    )
    expect(rankCommandEntries(entries, 'top earnings')).toHaveLength(0)
    expect(rankCommandEntries(entries, 'zzzz')).toHaveLength(0)
  })

  it('returns every entry in menu order for an empty query', () => {
    expect(rankCommandEntries(entries, '   ')).toEqual(entries)
  })

  it('labels the shortcut for the current platform', () => {
    expect(getCommandShortcutLabel('Mozilla/5.0 (Macintosh; Intel Mac OS X 14_0)')).toBe('⌘K')
    expect(getCommandShortcutLabel('Mozilla/5.0 (X11; Linux x86_64)')).toBe('Ctrl K')
  })
})
