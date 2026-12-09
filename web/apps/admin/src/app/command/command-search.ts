import type { NavGroup, NavItem } from '@/app/navigation/menu'

export interface CommandEntry {
  id: string
  label: string
  path: string
  icon: string
  group: string
  keywords: readonly string[]
}

export function buildCommandEntries(
  pinnedItems: readonly NavItem[],
  groups: readonly NavGroup[],
): CommandEntry[] {
  const pinned = pinnedItems.map((item) => toEntry(item, 'Pinned', item.icon))
  const grouped = groups.flatMap((group) =>
    group.items.map((item) => toEntry(item, group.title, item.icon || group.icon)),
  )
  return [...pinned, ...grouped]
}

function toEntry(item: NavItem, group: string, icon: string): CommandEntry {
  return {
    id: item.id,
    label: item.label,
    path: item.path,
    icon,
    group,
    keywords: item.keywords ?? [],
  }
}

function scoreTerm(entry: CommandEntry, term: string): number {
  const label = entry.label.toLowerCase()
  if (label === term) return 8
  if (label.startsWith(term)) return 6
  if (label.split(/[\s&/-]+/).some((word) => word.startsWith(term))) return 5
  if (label.includes(term)) return 4
  if (entry.keywords.some((keyword) => keyword.toLowerCase().startsWith(term))) return 3
  if (entry.group.toLowerCase().includes(term)) return 2
  if (entry.keywords.some((keyword) => keyword.toLowerCase().includes(term))) return 1
  return 0
}

export function rankCommandEntries(
  entries: readonly CommandEntry[],
  rawQuery: string,
): CommandEntry[] {
  const terms = rawQuery.trim().toLowerCase().split(/\s+/).filter(Boolean)
  if (terms.length === 0) return [...entries]

  return entries
    .map((entry, index) => {
      let total = 0
      for (const term of terms) {
        const score = scoreTerm(entry, term)
        if (score === 0) return null
        total += score
      }
      return { entry, total, index }
    })
    .filter((match): match is { entry: CommandEntry; total: number; index: number } =>
      Boolean(match),
    )
    .sort((left, right) => right.total - left.total || left.index - right.index)
    .map((match) => match.entry)
}

export function getCommandShortcutLabel(userAgent: string): string {
  return /Mac|iPhone|iPad/.test(userAgent) ? '⌘K' : 'Ctrl K'
}
