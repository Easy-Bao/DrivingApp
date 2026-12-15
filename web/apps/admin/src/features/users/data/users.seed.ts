import type { OperatorAccount, RbacRole } from '@/features/users/types'

export const OPERATOR_ROLE_OPTIONS: readonly string[] = ['Admin', 'Fleet', 'Finance', 'Support']

export const SEED_OPERATORS: readonly OperatorAccount[] = [
  {
    id: 'ADM-001',
    name: 'System Admin',
    email: 'admin@easyride.ph',
    role: 'Admin',
    department: 'Administration',
    mfaEnabled: true,
    lastActive: 'Active now',
    status: 'Active',
  },
  {
    id: 'ADM-002',
    name: 'Marisol Lim',
    email: 'marisol.lim@easyride.ph',
    role: 'Fleet',
    department: 'Fleet',
    mfaEnabled: true,
    lastActive: '12 mins ago',
    status: 'Active',
  },
  {
    id: 'ADM-003',
    name: 'Rafael Bautista',
    email: 'rafael.bautista@easyride.ph',
    role: 'Finance',
    department: 'Finance',
    mfaEnabled: true,
    lastActive: '1 hour ago',
    status: 'Active',
  },
  {
    id: 'ADM-004',
    name: 'Kristine Villanueva',
    email: 'kristine.v@easyride.ph',
    role: 'Support',
    department: 'Support',
    mfaEnabled: false,
    lastActive: 'Yesterday',
    status: 'Active',
  },
]

export const RBAC_PERMISSION_CATALOG: readonly string[] = [
  'Dispatch Override',
  'SOS Escalation',
  'Safety Moderation',
  'Top-Up Verification',
  'Settlement Ledger',
  'Driver Vetting',
  'Tariff & Surge',
  'Operator Access',
]

export const SEED_RBAC_ROLES: readonly RbacRole[] = [
  {
    id: 'ROLE-1',
    name: 'Admin',
    usersCount: 2,
    summary: 'Full configuration, ledger, and policy control.',
    scopes: [...RBAC_PERMISSION_CATALOG],
  },
  {
    id: 'ROLE-2',
    name: 'Fleet',
    usersCount: 6,
    summary: 'Dispatch queues, SOS response, and safety moderation.',
    scopes: ['Dispatch Override', 'SOS Escalation', 'Safety Moderation'],
  },
  {
    id: 'ROLE-3',
    name: 'Finance',
    usersCount: 3,
    summary: 'Top-up checks, settlements, and ledger exports.',
    scopes: ['Top-Up Verification', 'Settlement Ledger'],
  },
  {
    id: 'ROLE-4',
    name: 'Support',
    usersCount: 8,
    summary: 'Driver vetting, ticket resolution, and moderation.',
    scopes: ['Driver Vetting', 'Safety Moderation'],
  },
]
