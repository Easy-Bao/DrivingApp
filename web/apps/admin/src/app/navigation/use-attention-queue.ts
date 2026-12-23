import { computed } from 'vue'
import { formatCredits, topUpHistoryPathForDriver, usePendingTopUps } from '@/features/credits'
import { useExpiringDocuments, useVerificationDocuments } from '@/features/documents'
import { CASH_OUTCOME_LABELS, useSettlements } from '@/features/payments'
import {
  formatSafetyStatusLabel,
  SAFETY_CATEGORY_LABELS,
  useSafetyReports,
  useSosAlerts,
} from '@/features/trips'
import { useDriverApplications } from '@/features/users'
import { formatCentavos, formatPhp, formatTimestamp } from '@/shared'

export type AttentionTone = 'danger' | 'warning' | 'neutral'

export interface AttentionDetail {
  label: string
  value: string
  mono?: boolean
}

export interface AttentionAction {
  label: string
  to: string
}

export interface AttentionEntry {
  id: string
  title: string
  subtitle: string
  note?: string
  badge?: string
  badgeTone?: AttentionTone
  timestamp?: string
  details: readonly AttentionDetail[]
  primaryAction: AttentionAction
  secondaryAction?: AttentionAction
}

export interface AttentionItem {
  navId: string
  label: string
  shortLabel: string
  icon: string
  path: string
  count: number
  tone: AttentionTone
  entries: readonly AttentionEntry[]
}

const MAX_QUEUE_ENTRIES = 6

export function useAttentionQueue() {
  const driverApplications = useDriverApplications()
  const verificationDocs = useVerificationDocuments()
  const expiringDocs = useExpiringDocuments()
  const topUps = usePendingTopUps()
  const settlements = useSettlements()
  const sos = useSosAlerts()
  const safety = useSafetyReports()

  const activeSosEntries = computed<AttentionEntry[]>(() =>
    sos.alerts.value
      .filter((alert) => alert.status === 'Active')
      .slice(0, MAX_QUEUE_ENTRIES)
      .map((alert) => ({
        id: alert.id,
        title: alert.triggeredBy,
        subtitle: `${alert.tripId}${alert.corridor ? ` · ${alert.corridor}` : ''}`,
        note: [alert.reason, alert.details].filter(Boolean).join(' — ') || undefined,
        badge: alert.severity,
        badgeTone: alert.severity === 'Critical' ? 'danger' : 'warning',
        timestamp: formatTimestamp(alert.timeTriggered),
        details: [
          {
            label: 'Driver',
            value: [alert.driverName, alert.driverPlate].filter(Boolean).join(' · ') || '—',
          },
          { label: 'Rider', value: alert.riderName || '—' },
          ...(alert.driverPhone
            ? [{ label: 'Driver phone', value: alert.driverPhone, mono: true }]
            : []),
          ...(alert.coords ? [{ label: 'Coordinates', value: alert.coords, mono: true }] : []),
        ],
        primaryAction: { label: 'Open SOS alerts', to: '/trips/sos-alerts' },
      })),
  )

  const openSafetyEntries = computed<AttentionEntry[]>(() =>
    safety.reports.value
      .filter((report) => report.status === 'submitted' || report.status === 'under_review')
      .slice(0, MAX_QUEUE_ENTRIES)
      .map((report) => ({
        id: report.id,
        title: SAFETY_CATEGORY_LABELS[report.category],
        subtitle: `${report.reportedParty} · ${report.tripId}`,
        note: report.narrative || undefined,
        badge:
          report.severity === 'critical'
            ? 'Critical'
            : report.severity === 'high'
              ? 'High'
              : formatSafetyStatusLabel(report.status),
        badgeTone:
          report.severity === 'critical'
            ? 'danger'
            : report.severity === 'high'
              ? 'warning'
              : 'neutral',
        timestamp: formatTimestamp(report.submittedAt),
        details: [
          {
            label: 'Reported by',
            value: `${report.reporterRole === 'driver' ? 'Driver' : 'Rider'} · ${report.reporterName}`,
          },
          { label: 'Status', value: formatSafetyStatusLabel(report.status) },
          ...(report.corridor ? [{ label: 'Route', value: report.corridor }] : []),
          ...(report.reportedPhone
            ? [{ label: 'Reported phone', value: report.reportedPhone, mono: true }]
            : []),
        ],
        primaryAction: { label: 'Open safety reports', to: '/trips/safety-reports' },
      })),
  )

  const pendingApplications = computed(() =>
    driverApplications.applications.value.filter(
      (application) => application.status === 'Pending Review',
    ),
  )

  const pendingApplicationEntries = computed<AttentionEntry[]>(() =>
    pendingApplications.value.slice(0, MAX_QUEUE_ENTRIES).map((application) => {
      const pendingDocCount = application.slots.filter(
        (slot) => slot.document?.status === 'pending',
      ).length
      return {
        id: application.id,
        title: application.applicant,
        subtitle: [application.ref, application.vehicleType, application.plate]
          .filter(Boolean)
          .join(' · '),
        badge: `${pendingDocCount} pending`,
        badgeTone: 'neutral',
        timestamp: formatTimestamp(application.appliedAt),
        details: [
          { label: 'Driver ID', value: application.ref, mono: true },
          { label: 'Phone', value: application.phone || '—', mono: true },
          {
            label: 'Vehicle',
            value: [application.vehicleType, application.plate].filter(Boolean).join(' · ') || '—',
          },
          {
            label: 'Progress',
            value: `${application.approvedCount} of ${application.slots.length} approved`,
          },
        ],
        primaryAction: {
          label: 'Review application',
          to: `/users/driver-applications/${application.id}`,
        },
        secondaryAction: { label: 'All applications', to: '/users/driver-applications' },
      }
    }),
  )

  const pendingDocumentEntries = computed<AttentionEntry[]>(() =>
    verificationDocs.pendingDocuments.value.slice(0, MAX_QUEUE_ENTRIES).map((doc) => ({
      id: `doc-${doc.id}`,
      title: `${doc.driver} · ${doc.docType}`,
      subtitle: `${doc.ref}${doc.vehicle ? ` · ${doc.vehicle}` : ''}`,
      badge: doc.needsExpiry ? 'Expiry req.' : 'Pending',
      badgeTone: 'neutral',
      timestamp: formatTimestamp(doc.submittedAt),
      details: [
        { label: 'Document ID', value: doc.ref, mono: true },
        { label: 'Document type', value: doc.docType },
        { label: 'Phone', value: doc.driverPhone || '—', mono: true },
        { label: 'Vehicle', value: doc.vehicle || '—' },
      ],
      primaryAction: { label: 'Open verification', to: '/documents/verification' },
      secondaryAction: {
        label: 'View application',
        to: `/users/driver-applications/${doc.driverId}`,
      },
    })),
  )

  const expiringDocumentEntries = computed<AttentionEntry[]>(() =>
    expiringDocs.expiringDocuments.value.slice(0, MAX_QUEUE_ENTRIES).map((doc) => ({
      id: `exp-${doc.id}`,
      title: `${doc.driver} · ${doc.docType}`,
      subtitle: `${doc.ref} · Expires ${doc.expiresOn}`,
      badge: doc.daysLeft < 0 ? 'Expired' : doc.daysLeft === 0 ? 'Today' : `${doc.daysLeft}d left`,
      badgeTone: doc.daysLeft < 0 ? 'danger' : 'warning',
      details: [
        { label: 'Status', value: doc.status },
        { label: 'Expiry date', value: doc.expiresOn, mono: true },
        { label: 'Phone', value: doc.driverPhone || '—', mono: true },
        { label: 'Vehicle', value: doc.vehicle || '—' },
      ],
      primaryAction: { label: 'Open expiring queue', to: '/documents/expiring' },
      secondaryAction: {
        label: 'View application',
        to: `/users/driver-applications/${doc.driverId}`,
      },
    })),
  )

  const pendingTopUpEntries = computed<AttentionEntry[]>(() =>
    topUps.pendingTopUps.value.slice(0, MAX_QUEUE_ENTRIES).map((topUp) => ({
      id: `topup-${topUp.id}`,
      title: `${topUp.driverName} · ${formatPhp(topUp.amount)}`,
      subtitle: `${topUp.reference}${topUp.payerReference ? ` · ${topUp.payerReference}` : ''}`,
      badge: formatCredits(topUp.amount),
      badgeTone: 'neutral',
      timestamp: formatTimestamp(topUp.createdAt),
      details: [
        { label: 'Top-up ID', value: topUp.reference, mono: true },
        { label: 'Bank ref', value: topUp.payerReference || '—', mono: true },
        { label: 'Driver phone', value: topUp.driverPhone || '—', mono: true },
        {
          label: 'After approval',
          value: formatCredits(topUp.driverBalance + topUp.amount),
          mono: true,
        },
      ],
      primaryAction: {
        label: 'Review top-up',
        to: `/payments/top-ups?q=${encodeURIComponent(topUp.reference)}`,
      },
      secondaryAction: {
        label: 'Driver history',
        to: topUpHistoryPathForDriver({ phone: topUp.driverPhone, name: topUp.driverName }),
      },
    })),
  )

  const pendingSettlementEntries = computed<AttentionEntry[]>(() =>
    settlements.pendingSettlements.value.slice(0, MAX_QUEUE_ENTRIES).map((record) => ({
      id: record.id,
      title: `${record.driverName} · ${formatCentavos(record.shortfallCentavos)} unpaid`,
      subtitle: `${record.tripId} · ${CASH_OUTCOME_LABELS[record.cashOutcome]}`,
      badge: CASH_OUTCOME_LABELS[record.cashOutcome],
      badgeTone:
        record.cashOutcome === 'refused' || record.cashOutcome === 'disputed'
          ? 'danger'
          : 'warning',
      timestamp: formatTimestamp(record.completedAt || record.recordedAt),
      details: [
        { label: 'Settlement', value: record.id, mono: true },
        { label: 'Rider', value: record.passengerName || '—' },
        { label: 'Gross fare', value: formatCentavos(record.grossFareCentavos), mono: true },
        { label: 'Unpaid', value: formatCentavos(record.shortfallCentavos), mono: true },
      ],
      note: record.routeSummary || undefined,
      primaryAction: {
        label: 'Review settlement',
        to: `/payments/settlements/${record.settlementId}`,
      },
      secondaryAction: { label: 'All settlements', to: '/payments/settlements' },
    })),
  )

  const queue = computed<AttentionItem[]>(() => [
    {
      navId: 'sos-alerts',
      label: 'Active SOS alerts',
      shortLabel: 'SOS Alerts',
      icon: 'lucide:siren',
      path: '/trips/sos-alerts',
      count: sos.activeAlertsCount.value,
      tone: 'danger',
      entries: activeSosEntries.value,
    },
    {
      navId: 'safety-reports',
      label: 'Open safety reports',
      shortLabel: 'Safety Reports',
      icon: 'lucide:shield-alert',
      path: '/trips/safety-reports',
      count: safety.openReportCount.value,
      tone: 'warning',
      entries: openSafetyEntries.value,
    },
    {
      navId: 'driver-applications',
      label: 'Driver applications to review',
      shortLabel: 'Driver Applications',
      icon: 'lucide:user-plus',
      path: '/users/driver-applications',
      count: pendingApplications.value.length,
      tone: 'neutral',
      entries: pendingApplicationEntries.value,
    },
    {
      navId: 'document-verification',
      label: 'Documents to verify',
      shortLabel: 'Verification',
      icon: 'lucide:file-badge',
      path: '/documents/verification',
      count: verificationDocs.pendingDocuments.value.length,
      tone: 'neutral',
      entries: pendingDocumentEntries.value,
    },
    {
      navId: 'expiring-documents',
      label: 'Documents expiring soon',
      shortLabel: 'Expiring Documents',
      icon: 'lucide:file-clock',
      path: '/documents/expiring',
      count: expiringDocs.expiringDocuments.value.length,
      tone: 'warning',
      entries: expiringDocumentEntries.value,
    },
    {
      navId: 'credit-top-ups',
      label: 'Credit top-ups to review',
      shortLabel: 'Credit Top-ups',
      icon: 'lucide:badge-plus',
      path: '/payments/top-ups',
      count: topUps.pendingTopUps.value.length,
      tone: 'neutral',
      entries: pendingTopUpEntries.value,
    },
    {
      navId: 'settlements',
      label: 'Unconfirmed cash to review',
      shortLabel: 'Settlements',
      icon: 'lucide:coins',
      path: '/payments/settlements',
      count: settlements.pendingSettlements.value.length,
      tone: 'neutral',
      entries: pendingSettlementEntries.value,
    },
  ])

  const loading = computed(
    () =>
      sos.loading.value ||
      safety.loading.value ||
      driverApplications.loading.value ||
      verificationDocs.loading.value ||
      expiringDocs.loading.value ||
      topUps.loading.value ||
      settlements.loading.value,
  )

  async function refreshAll(): Promise<void> {
    await Promise.all([
      sos.refresh(),
      safety.refresh(),
      driverApplications.refresh(),
      verificationDocs.refresh(),
      expiringDocs.refresh(),
      topUps.refresh(),
      settlements.refresh(),
    ])
  }

  return { queue, loading, refreshAll }
}
