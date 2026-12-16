import { beforeEach, describe, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import ExpiringDocumentsPage from '@/features/documents/pages/ExpiringDocumentsPage.vue'
import { documentPayload, installFakeDocumentServer } from '../../../support/fake-document-server'

function button(wrapper: ReturnType<typeof mount>, text: string) {
  return wrapper.findAll('button').find((candidate) => candidate.text().includes(text))
}

describe('ExpiringDocumentsPage', () => {
  beforeEach(() => {
    vi.useFakeTimers({ toFake: ['Date'] })
    vi.setSystemTime(new Date('2026-12-15T04:00:00Z'))
  })

  it('lists expiring and expired documents and reminds one driver', async () => {
    const server = installFakeDocumentServer([
      documentPayload({ id: 4, status: 'approved', expires_on: '2026-12-25' }),
      documentPayload({
        id: 5,
        status: 'approved',
        expires_on: '2026-12-10',
        driver_name: 'Danilo Mendoza',
        document_type: 'vehicle_registration',
      }),
    ])
    const wrapper = mount(ExpiringDocumentsPage)
    await flushPromises()

    expect(wrapper.text()).toContain('2026-12-25')
    expect(wrapper.text()).toContain('(10d)')
    expect(wrapper.text()).toContain('(5d ago)')
    expect(wrapper.text()).toContain('Expired')
    expect(wrapper.text()).toContain('Remind All Due (2)')

    await button(wrapper, 'Send Reminder')!.trigger('click')
    await flushPromises()

    expect(server.calls.some((call) => call.path.endsWith('/expiry-reminder'))).toBe(true)
    expect(wrapper.text()).toContain('Reminder sent to')
    expect(wrapper.text()).toContain('Reminder Sent')
    expect(wrapper.text()).toContain('Remind All Due (1)')
  })

  it('reminds every due driver at once after confirmation', async () => {
    installFakeDocumentServer([
      documentPayload({ id: 4, status: 'approved', expires_on: '2026-12-25' }),
      documentPayload({ id: 6, status: 'approved', expires_on: '2026-12-26', driver_id: 41 }),
    ])
    const wrapper = mount(ExpiringDocumentsPage)
    await flushPromises()

    await button(wrapper, 'Remind All Due')!.trigger('click')
    await button(wrapper, 'Send reminders')!.trigger('click')
    await flushPromises()

    expect(wrapper.text()).toContain('Reminder sent to 2 drivers.')
    expect(button(wrapper, 'Remind All Due')!.attributes('disabled')).toBeDefined()
  })

  it('keeps an expired document marked Expired even after a reminder is sent', async () => {
    installFakeDocumentServer([
      documentPayload({
        id: 7,
        status: 'approved',
        expires_on: '2026-12-10',
        driver_name: 'Danilo Mendoza',
      }),
    ])
    const wrapper = mount(ExpiringDocumentsPage)
    await flushPromises()

    await button(wrapper, 'Send Reminder')!.trigger('click')
    await flushPromises()

    expect(wrapper.text()).toContain('Expired')
    expect(wrapper.text()).toContain('Reminded')
  })
})
