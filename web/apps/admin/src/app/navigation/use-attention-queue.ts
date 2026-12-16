import { computed } from 'vue'
import { usePendingTopUps } from '@/features/credits'
import { useExpiringDocuments, useVerificationDocuments } from '@/features/documents'
import { useSettlements } from '@/features/payments'
import { useSafetyReports, useSosAlerts } from '@/features/trips'
import { useDriverApplications } from '@/features/users'

export type AttentionTone = 'danger' | 'warning' | 'neutral'

export interface AttentionItem {
  navId: string
  label: string
  icon: string
  path: string
  count: number
  tone: AttentionTone
}

export function useAttentionQueue() {
  const { applications } = useDriverApplications()
  const { pendingDocuments } = useVerificationDocuments()
  const { expiringDocuments } = useExpiringDocuments()
  const { pendingTopUps } = usePendingTopUps()
  const { pendingSettlements } = useSettlements()
  const { activeAlertsCount } = useSosAlerts()
  const { openReportCount } = useSafetyReports()

  const queue = computed<AttentionItem[]>(() => [
    {
      navId: 'sos-alerts',
      label: 'Active SOS alerts',
      icon: 'lucide:siren',
      path: '/trips/sos-alerts',
      count: activeAlertsCount.value,
      tone: 'danger',
    },
    {
      navId: 'safety-reports',
      label: 'Open safety reports',
      icon: 'lucide:shield-alert',
      path: '/trips/safety-reports',
      count: openReportCount.value,
      tone: 'warning',
    },
    {
      navId: 'driver-applications',
      label: 'Driver applications to review',
      icon: 'lucide:user-plus',
      path: '/users/driver-applications',
      count: applications.value.filter((application) => application.status === 'Pending Review')
        .length,
      tone: 'neutral',
    },
    {
      navId: 'document-verification',
      label: 'Documents to verify',
      icon: 'lucide:file-badge',
      path: '/documents/verification',
      count: pendingDocuments.value.length,
      tone: 'neutral',
    },
    {
      navId: 'expiring-documents',
      label: 'Documents expiring soon',
      icon: 'lucide:file-clock',
      path: '/documents/expiring',
      count: expiringDocuments.value.length,
      tone: 'warning',
    },
    {
      navId: 'credit-top-ups',
      label: 'Credit top-ups to review',
      icon: 'lucide:badge-plus',
      path: '/payments/top-ups',
      count: pendingTopUps.value.length,
      tone: 'neutral',
    },
    {
      navId: 'settlements',
      label: 'Unconfirmed cash to review',
      icon: 'lucide:coins',
      path: '/payments/settlements',
      count: pendingSettlements.value.length,
      tone: 'neutral',
    },
  ])

  return { queue }
}
