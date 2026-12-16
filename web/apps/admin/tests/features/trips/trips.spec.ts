import { describe, expect, it } from 'vitest'
import {
  formatKilometres,
  formatMinutes,
  toBidSession,
  toCancellationCase,
  toSafetyReport,
  toSosIncident,
  toTimelineEntry,
  toTripRecord,
  useCancellationDisputes,
  useSafetyReports,
  useSosAlerts,
  useTrips,
} from '@/features/trips'
import {
  bidSessionPayload,
  emergencyPayload,
  installFakeTripsServer,
  safetyReportPayload,
  tripPayload,
} from '../../support/fake-trips-server'

describe('trips feature stores & state guards', () => {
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
      paymentMethod: 'Cash',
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

  it('maps safety reports, emergencies and cancellation cases', () => {
    const report = toSafetyReport(safetyReportPayload({ category: 'no_show', status: 'weird' }))
    expect(report).toMatchObject({ id: 'RPT-3', category: 'no_show', status: 'submitted' })

    const sos = toSosIncident(emergencyPayload({ pickup: { name: '', point: null } }))
    expect(sos).toMatchObject({
      severity: 'Critical',
      status: 'Active',
      coords: '',
      latitude: null,
    })
    expect(toSosIncident(emergencyPayload({ resolved_at: '2026-12-15T03:00:00Z' })).status).toBe(
      'Resolved',
    )

    const trip = toTripRecord(
      tripPayload({
        status: 'cancelled',
        cancellation: {
          reason: 'vehicle_problem',
          responsibility: 'driver_fault',
          details: '',
          cancelled_by: 'driver',
          review: {
            responsibility: 'driver_fault',
            note: 'Flat tyre confirmed',
            reviewer_name: 'Fleet Operator',
            reviewed_at: '2026-12-15T03:00:00Z',
          },
        },
      }),
    )
    expect(toCancellationCase(trip)).toMatchObject({
      cancelledBy: 'Driver (Brandon Lee)',
      reason: 'Vehicle problem',
      needsReview: false,
      reviewNote: 'Flat tyre confirmed',
    })
    expect(toCancellationCase(toTripRecord(tripPayload()))).toBeNull()
  })

  it('requires notes before saving any safety decision', async () => {
    installFakeTripsServer({ reports: [safetyReportPayload()], emergencies: [emergencyPayload()] })
    const { reports, refresh: refreshReports, moderateReport } = useSafetyReports()
    const { alerts, refresh: refreshAlerts, resolveAlert } = useSosAlerts()
    const { resolveDispute } = useCancellationDisputes()
    await Promise.all([refreshReports(), refreshAlerts()])

    expect(
      (await moderateReport(reports.value[0]!, { status: 'resolved', moderationNote: ' ' })).ok,
    ).toBe(false)
    expect((await resolveAlert(alerts.value[0]!, '')).ok).toBe(false)
    const fakeCase = toCancellationCase(
      toTripRecord(
        tripPayload({
          status: 'cancelled',
          cancellation: {
            reason: '',
            responsibility: 'pending_review',
            details: '',
            cancelled_by: '',
          },
        }),
      ),
    )!
    expect((await resolveDispute(fakeCase, { responsibility: 'no_fault', auditNote: '' })).ok).toBe(
      false,
    )
    expect((await resolveAlert(alerts.value[0]!, 'Called both, everyone safe')).ok).toBe(true)
    expect(alerts.value[0]?.status).toBe('Resolved')

    const timeline = toTimelineEntry({
      id: 44,
      type: 'ride.cancellation_reviewed',
      from_status: 'cancelled',
      to_status: 'cancelled',
      reason: '',
      responsibility: 'driver_fault',
      details: 'Driver stopped moving.',
      at: '2026-12-15T03:00:00Z',
      actor_name: 'Fleet Operator',
      actor_role: 'admin',
    })
    expect(timeline.label).toBe('Cancellation reviewed')
    expect(timeline.detail).toBe('Driver Fault · Driver stopped moving.')
  })
})
