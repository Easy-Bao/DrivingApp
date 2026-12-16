import { ROLE_PROFILES } from '@/core'
import type { AuditLogEntry } from '@/features/settings/types'

export const INITIAL_AUDIT_LOGS: readonly AuditLogEntry[] = [
  {
    id: 'AUD-7016-8904',
    actor: 'System Admin',
    role: ROLE_PROFILES.admin.label,
    action: 'WALLET_TOPUP_VERIFIED',
    targetEntity: 'TOP-8921 (Rodelio Cruz · +₱500.00)',
    ipAddress: '103.164.28.41',
    severity: 'Info',
    timestamp: 'Today, 09:45 AM PHT',
    payloadDiff:
      '{"status": "Verified", "amount_centavos": 50000, "wallet_balance_centavos": 71850, "ref": "QR-TXN-8829104"}',
  },
  {
    id: 'AUD-7016-8903',
    actor: 'Ramon Villanueva',
    role: ROLE_PROFILES.fleet.label,
    action: 'DRIVER_SUSPENDED',
    targetEntity: 'DRV-7016-501 (Lito Evangelista)',
    ipAddress: '103.164.28.44',
    severity: 'Critical',
    timestamp: 'Today, 08:20 AM PHT',
    payloadDiff:
      '{"status": "Suspended", "report_id": "RPT-7016-406", "reason": "Pending safety hearing"}',
  },
  {
    id: 'AUD-7016-8902',
    actor: 'Clarisse Mendoza',
    role: ROLE_PROFILES.finance.label,
    action: 'SURGE_OVERRIDE_UPDATED',
    targetEntity: 'ZN-PAG-02 (Integrated Bus Terminal)',
    ipAddress: '103.164.28.50',
    severity: 'Warning',
    timestamp: 'Yesterday, 06:15 PM PHT',
    payloadDiff: `{"previous_surge": "1.4x", "new_surge": "1.8x", "ceiling": "2.5x"}`,
  },
  {
    id: 'AUD-7016-8901',
    actor: 'System Admin',
    role: ROLE_PROFILES.admin.label,
    action: 'QRPH_IMAGE_ROTATED',
    targetEntity: 'ACC-QR-GCASH (QRPH-PAG-8801)',
    ipAddress: '103.164.28.41',
    severity: 'Info',
    timestamp: 'Nov 09, 2026 · 04:05 PM PHT',
    payloadDiff: '{"channel": "GCash Business (QRPh)", "merchant_code": "QRPH-PAG-8801"}',
  },
]
