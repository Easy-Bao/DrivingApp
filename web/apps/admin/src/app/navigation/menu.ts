import { moduleRoutes } from '@/app/router/modules'
import type { NavGroupId, NavPlacement } from '@/shared/routing'

export type NavSectionId = 'operations' | 'configuration' | 'administration'

export interface NavItem {
  id: string
  label: string
  icon: string
  path: string
  badge?: string | number
  badgeClass?: string
  keywords?: readonly string[]
}

export interface NavGroup {
  id: NavGroupId
  section: NavSectionId
  title: string
  icon: string
  items: NavItem[]
  defaultExpanded?: boolean
}

export interface NavSection {
  id: NavSectionId
  label: string
}

type NavGroupFrame = Omit<NavGroup, 'items'>

export const navigationSections: readonly NavSection[] = [
  { id: 'operations', label: 'Operations' },
  { id: 'configuration', label: 'Configuration' },
  { id: 'administration', label: 'Administration' },
]

const NAV_GROUP_FRAMES: readonly NavGroupFrame[] = [
  {
    id: 'users',
    section: 'operations',
    title: 'Users & Fleet',
    icon: 'lucide:users',
    defaultExpanded: true,
  },
  {
    id: 'documents',
    section: 'operations',
    title: 'Compliance',
    icon: 'lucide:file-check',
    defaultExpanded: false,
  },
  {
    id: 'trips',
    section: 'operations',
    title: 'Trips & Safety',
    icon: 'lucide:route',
    defaultExpanded: false,
  },
  {
    id: 'payments',
    section: 'operations',
    title: 'Finance',
    icon: 'lucide:credit-card',
    defaultExpanded: false,
  },
  {
    id: 'support',
    section: 'operations',
    title: 'Support',
    icon: 'lucide:headset',
    defaultExpanded: false,
  },
  {
    id: 'reports',
    section: 'operations',
    title: 'Reports',
    icon: 'lucide:bar-chart-3',
    defaultExpanded: false,
  },
  {
    id: 'pricing-config',
    section: 'configuration',
    title: 'Pricing',
    icon: 'lucide:calculator',
    defaultExpanded: true,
  },
  {
    id: 'governance',
    section: 'administration',
    title: 'Access & Audit',
    icon: 'lucide:lock-keyhole',
    defaultExpanded: false,
  },
]

function navItemsAt(placement: NavPlacement): NavItem[] {
  return moduleRoutes.flatMap((route) => {
    const nav = route.meta?.nav
    if (!nav || nav.placement !== placement) return []
    return [
      {
        id: String(route.name),
        label: nav.label,
        icon: nav.icon,
        path: route.path,
        keywords: nav.keywords,
      },
    ]
  })
}

export const pinnedNavItems: readonly NavItem[] = navItemsAt('pinned')

export const navigationGroups: NavGroup[] = NAV_GROUP_FRAMES.map((frame) => ({
  ...frame,
  items: navItemsAt(frame.id),
}))

export const allNavigationItems: readonly NavItem[] = [
  ...pinnedNavItems,
  ...navigationGroups.flatMap((group) => group.items),
]
