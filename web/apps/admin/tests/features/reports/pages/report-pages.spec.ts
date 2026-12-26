import { describe, expect, it } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import TripsReportPage from '@/features/reports/pages/TripReportPage.vue'
import RevenueReportPage from '@/features/reports/pages/RevenueReportPage.vue'
import CancellationsReportPage from '@/features/reports/pages/CancellationReportPage.vue'
import PeakHoursReportPage from '@/features/reports/pages/PeakHoursReportPage.vue'
import DocumentExpiryReportPage from '@/features/reports/pages/DocumentExpiryReportPage.vue'
import DriverPerformancePage from '@/features/reports/pages/DriverPerformanceReportPage.vue'
import { installFakeReportsServer } from '../../../support/fake-reports-server'

async function choosePeriod(wrapper: ReturnType<typeof mount>, label: string) {
  await wrapper.find('button[aria-label="Report period"]').trigger('click')
  await wrapper
    .findAll('[role="option"]')
    .find((option) => option.text() === label)!
    .trigger('click')
  await flushPromises()
}

describe('reports pages', () => {
  it('shows live trip totals, downloads CSV and reloads for a new period', async () => {
    const server = installFakeReportsServer({
      trips: [
        {
          day: '2026-12-14',
          requested: 5,
          completed: 3,
          cancelled: 2,
          distance_km: 12.4,
          completed_fares: 9000,
        },
        {
          day: '2026-12-13',
          requested: 3,
          completed: 3,
          cancelled: 0,
          distance_km: 7,
          completed_fares: 6000,
        },
      ],
    })
    const wrapper = mount(TripsReportPage)
    await flushPromises()

    expect(server.requests[0]).toBe('/v1/admin/reports/trips?range=last-30-days')
    expect(wrapper.text()).toContain('₱150.00')
    expect(wrapper.text()).toContain('75%')
    expect(wrapper.text()).toContain('12.4 km')

    await wrapper
      .findAll('button')
      .find((button) => button.text() === 'Download CSV')!
      .trigger('click')
    expect(HTMLAnchorElement.prototype.click).toHaveBeenCalledTimes(1)

    await choosePeriod(wrapper, 'Today')
    expect(server.requests[server.requests.length - 1]).toBe('/v1/admin/reports/trips?range=today')
    expect(wrapper.text()).toContain('No trips in this period')
  })

  it('totals revenue and labels cancellations by party and responsibility', async () => {
    installFakeReportsServer({
      revenue: [
        {
          day: '2026-12-14',
          top_ups: 2,
          credits: 300,
          paid_amount: 25200,
          commission_amount: 4200,
        },
        {
          day: '2026-12-13',
          top_ups: 1,
          credits: 50,
          paid_amount: 4200,
          commission_amount: 700,
        },
      ],
      cancellations: [
        {
          reason: 'driver_no_show',
          cancelled_by: 'rider',
          responsibility: 'driver_fault',
          cancellations: 3,
          lost_fares: 9000,
        },
        {
          reason: 'changed_mind',
          cancelled_by: 'rider',
          responsibility: 'pending_review',
          cancellations: 1,
          lost_fares: 2500,
        },
      ],
    })
    const revenue = mount(RevenueReportPage)
    await flushPromises()
    expect(revenue.text()).toContain('₱294.00')
    expect(revenue.text()).toContain('₱49.00')
    expect(revenue.text()).toContain('350')
    expect(revenue.text()).not.toContain('Driver Payout')

    const cancellations = mount(CancellationsReportPage)
    await flushPromises()
    expect(cancellations.text()).toContain('Driver no show')
    expect(cancellations.text()).toContain('Not Reviewed')
    expect(cancellations.text()).toContain('By Rider')
    expect(cancellations.text()).toContain('75%')
  })

  it('highlights the busiest hour, driver offers and expired documents', async () => {
    installFakeReportsServer({
      'peak-hours': [
        { hour: 7, requested: 2, completed: 1, cancelled: 1, average_fare: 3000 },
        { hour: 17, requested: 6, completed: 5, cancelled: 1, average_fare: 2500 },
      ],
      drivers: [
        {
          driver_id: 3,
          name: 'Brandon Lee',
          plate_number: '6184-ND',
          completed: 17,
          driver_cancelled: 1,
          completed_fares: 50000,
          offers: 20,
          offers_won: 15,
          rating: 4.67,
          ratings: 3,
        },
      ],
      'document-expiry': [
        { month: '2026-01-01', document_type: 'driver_license', documents: 1 },
        { month: '2099-01-01', document_type: 'vehicle_insurance', documents: 2 },
      ],
    })
    const peak = mount(PeakHoursReportPage)
    await flushPromises()
    expect(peak.text()).toContain('Busiest hour: 5 PM – 6 PM')

    const drivers = mount(DriverPerformancePage)
    await flushPromises()
    expect(drivers.text()).toContain('15 / 20')
    expect(drivers.text()).toContain('4.67')
    expect(drivers.text()).toContain('(3)')

    const expiry = mount(DocumentExpiryReportPage, { global: { stubs: { RouterLink: true } } })
    await flushPromises()
    expect(expiry.text()).toContain('Driver License')
    expect(expiry.text()).toContain('Insurance')
    expect(expiry.text()).toContain('Expired')
    expect(expiry.find('button[aria-label="Report period"]').exists()).toBe(false)
  })
})
