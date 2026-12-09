import { computed } from 'vue'
import { useExpiringDocuments, useVerificationDocuments } from '@/features/documents'
import { useSettlements, useTopups } from '@/features/payments'
import { useSupportTickets } from '@/features/support'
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
  const { pendingDocs } = useVerificationDocuments()
  const { expiringDocs } = useExpiringDocuments()
  const { pendingTopups } = useTopups()
  const { pendingSettlements } = useSettlements()
  const { openTicketCount } = useSupportTickets()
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
      count: pendingDocs.value.length,
      tone: 'neutral',
    },
    {
      navId: 'expiring-documents',
      label: 'Documents expiring soon',
      icon: 'lucide:file-clock',
      path: '/documents/expiring',
      count: expiringDocs.value.length,
      tone: 'warning',
    },
    {
      navId: 'topups',
      label: 'Top-ups to verify',
      icon: 'lucide:wallet',
      path: '/payments/topups',
      count: pendingTopups.value.length,
      tone: 'neutral',
    },
    {
      navId: 'settlements',
      label: 'Settlements to release',
      icon: 'lucide:coins',
      path: '/payments/settlements',
      count: pendingSettlements.value.length,
      tone: 'neutral',
    },
    {
      navId: 'tickets-complaints',
      label: 'Open support tickets',
      icon: 'lucide:message-square-warning',
      path: '/support/tickets',
      count: openTicketCount.value,
      tone: 'neutral',
    },
  ])

  return { queue }
}
