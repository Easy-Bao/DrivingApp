import { beforeEach, describe, expect, it } from 'vitest'
import { resetSettingsForTesting, useAuditLogs } from '@/features/settings'
import {
  resetTripsForTesting,
  formatKilometres,
  formatMinutes,
  toBidSession,
  toTripRecord,
  useCancellationDisputes,
  useSafetyReports,
  useSosAlerts,
  useTrips,
} from '@/features/trips'
import {
  bidSessionPayload,
  installFakeTripsServer,
  tripPayload,
} from '../../support/fake-trips-server'

describe('trips feature stores & state guards', () => {
  beforeEach(() => {
    resetSettingsForTesting()
    resetTripsForTesting()
  })

  it('maps live trips and bidding sessions', () => {
    const active = toTripRecord(
      tripPayload({ status: 'requested', driver: null, plate_number: '' }),
    )
    expect(active).toMatchObject({
      status: 'Dispatching',
      stage: 'Finding a driver',
      driver: null,
      driverId: null,
      plateNumber: null,
    })
    expect(toTripRecord(tripPayload({ status: 'in_transit' })).status).toBe('In Progress')
    expect(formatMinutes(75)).toBe('1 h 15 min')
    expect(formatKilometres(null)).toBe('—')

    const session = toBidSession(
      bidSessionPayload({ expires_at: '2026-12-15T02:05:00Z', fare_discount: 'senior' }),
      Date.parse('2026-12-15T02:06:00Z'),
    )
    expect(session).toMatchObject({
      status: 'expired',
      discount: 'Senior',
      requestMode: 'Broadcast',
    })
  })

  it('computes completion and average completed fare from live trips', async () => {
    installFakeTripsServer({
      trips: [
        tripPayload({ id: 1, fare_amount: 10000 }),
        tripPayload({ id: 2, fare_amount: 20000 }),
        tripPayload({ id: 3, status: 'cancelled', fare_amount: 99999 }),
        tripPayload({ id: 4, status: 'accepted' }),
      ],
    })
    const { refresh, completionRateLabel, averageFareCentavos, activeCount } = useTrips()
    await refresh()

    expect(completionRateLabel.value).toBe('66.7%')
    expect(averageFareCentavos.value).toBe(15000)
    expect(activeCount.value).toBe(1)
  })

  it('enforces investigation notes on disputes, safety reports, and SOS resolutions', () => {
    const { disputes, resolveDispute } = useCancellationDisputes()
    const { reports, moderateReport } = useSafetyReports()
    const { alerts, activeAlertsCount, notifyResponders, resolveAlert } = useSosAlerts()
    const { logs } = useAuditLogs()

    expect(
      resolveDispute('CAN-7016-301', {
        responsibility: 'no_fault',
        waiveFee: true,
        auditNote: '  ',
      }).ok,
    ).toBe(false)
    expect(
      resolveDispute('CAN-7016-301', {
        responsibility: 'no_fault',
        waiveFee: true,
        auditNote: 'Verified junction congestion via telemetry',
      }).ok,
    ).toBe(true)
    expect(disputes.value[0]!.cancellationFeeCentavos).toBe(0)
    expect(disputes.value[0]!.disputeStatus).toBe('Fee Waived & Overridden')

    expect(moderateReport('RPT-7016-409', { status: 'resolved', moderationNote: '' }).ok).toBe(
      false,
    )
    expect(
      moderateReport('RPT-7016-409', {
        status: 'resolved',
        moderationNote: 'Verified TODA ID card in person',
      }).ok,
    ).toBe(true)
    expect(reports.value[0]!.status).toBe('resolved')

    expect(notifyResponders('SOS-7016-104').ok).toBe(true)
    expect(alerts.value[0]!.responderNotified).toBe(true)
    expect(activeAlertsCount.value).toBe(2)
    expect(resolveAlert('SOS-7016-104', '   ').ok).toBe(false)
    expect(resolveAlert('SOS-7016-104', 'Patrol confirmed safe transfer').ok).toBe(true)
    expect(activeAlertsCount.value).toBe(1)
    expect(logs.value[0]!.action).toBe('SOS_ALERT_RESOLVED')

    resetTripsForTesting()
    expect(activeAlertsCount.value).toBe(2)
  })
})
