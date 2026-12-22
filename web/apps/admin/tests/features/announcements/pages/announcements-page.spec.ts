import { describe, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import AnnouncementsPage from '@/features/announcements/pages/AnnouncementsPage.vue'
import type { AnnouncementPayload } from '@/features/announcements'

function installFakeAnnouncementsServer(recipients: number) {
  const sent: AnnouncementPayload[] = []
  const posted: unknown[] = []
  const json = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })
  const fetchMock = vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
    const path = new URL(String(input), window.location.origin).pathname.replace(/^\/api/, '')
    const method = (init?.method ?? 'GET').toUpperCase()
    if (path !== '/v1/admin/announcements') return json({ message: 'Offline in tests.' }, 503)
    if (method === 'GET') return json({ items: [...sent].reverse() })
    const body = JSON.parse(String(init?.body)) as AnnouncementPayload
    posted.push(body)
    if (recipients === 0) {
      return json(
        { message: 'No active account matches this audience yet, so nothing was sent.' },
        409,
      )
    }
    const created = {
      ...body,
      id: sent.length + 1,
      recipient_count: recipients,
      sent_by_name: 'Ops Admin',
      created_at: '2026-12-21T04:00:00Z',
    }
    sent.push(created)
    return json(created, 201)
  })
  vi.stubGlobal('fetch', fetchMock)
  return { posted }
}

function dialogButton(label: string) {
  return Array.from(document.body.querySelectorAll('button')).find(
    (item) => item.textContent?.trim() === label && item.closest('[role="dialog"]'),
  ) as HTMLButtonElement | undefined
}

async function fill(wrapper: ReturnType<typeof mount>, title: string, body: string) {
  await wrapper.find('#announcement-title').setValue(title)
  await wrapper.find('#announcement-body').setValue(body)
}

describe('admin/announcements page', () => {
  it('checks the draft, asks for confirmation and then lists the sent announcement', async () => {
    const server = installFakeAnnouncementsServer(20)
    const wrapper = mount(AnnouncementsPage, { attachTo: document.body })
    await flushPromises()
    expect(wrapper.text()).toContain('No announcements yet')

    await wrapper.find('#announcement-form').trigger('submit')
    expect(wrapper.find('[role="alert"]').text()).toBe('Write a title.')
    expect(dialogButton('Send Now')).toBeUndefined()

    await wrapper.find('input[value="everyone"]').setValue(true)
    await fill(wrapper, '  Pilot starts Monday ', 'Please update the app before 8 AM.')
    expect(wrapper.text()).toContain('every active driver and rider')
    await wrapper.find('#announcement-form').trigger('submit')
    expect(server.posted).toHaveLength(0)

    dialogButton('Send Now')!.click()
    await flushPromises()

    expect(server.posted).toEqual([
      {
        audience: 'everyone',
        title: 'Pilot starts Monday',
        body: 'Please update the app before 8 AM.',
      },
    ])
    expect(wrapper.text()).toContain('Added to 20 inboxes.')
    expect(wrapper.text()).not.toContain('within a minute')
    expect(wrapper.find('thead').text()).toContain('Recipients')
    expect(wrapper.text()).toContain('Ops Admin')
    expect((wrapper.find('#announcement-title').element as HTMLInputElement).value).toBe('')
    wrapper.unmount()
  })

  it('keeps the draft and shows why when nobody matches the audience', async () => {
    installFakeAnnouncementsServer(0)
    const wrapper = mount(AnnouncementsPage, { attachTo: document.body })
    await flushPromises()

    await fill(wrapper, 'Riders only', 'Hello riders.')
    await wrapper.find('#announcement-form').trigger('submit')
    dialogButton('Send Now')!.click()
    await flushPromises()

    expect(wrapper.find('[role="alert"]').text()).toContain('No active account matches')
    expect((wrapper.find('#announcement-title').element as HTMLInputElement).value).toBe(
      'Riders only',
    )
    wrapper.unmount()
  })

  it('shows only the error when the history cannot load', async () => {
    vi.stubGlobal(
      'fetch',
      vi.fn(
        async () =>
          new Response(JSON.stringify({ message: 'Offline in tests.' }), {
            status: 503,
            headers: { 'Content-Type': 'application/json' },
          }),
      ),
    )
    const wrapper = mount(AnnouncementsPage)
    await flushPromises()
    expect(wrapper.text()).toContain('Offline in tests.')
    expect(wrapper.text()).not.toContain('Loading announcements…')
  })

  it('warns against resending when the reply to a send is lost', async () => {
    const sent: AnnouncementPayload[] = []
    vi.stubGlobal(
      'fetch',
      vi.fn(async (_input: RequestInfo | URL, init?: RequestInit) => {
        if (init?.method === 'POST') {
          sent.push({
            ...JSON.parse(String(init.body)),
            id: 1,
            recipient_count: 3,
            sent_by_name: 'Ops Admin',
            created_at: '2026-12-21T04:00:00Z',
          })
          throw new TypeError('Failed to fetch')
        }
        return new Response(JSON.stringify({ items: sent }), {
          status: 200,
          headers: { 'Content-Type': 'application/json' },
        })
      }),
    )
    const wrapper = mount(AnnouncementsPage, { attachTo: document.body })
    await flushPromises()
    await fill(wrapper, 'Pilot starts Monday', 'Update the app.')
    await wrapper.find('#announcement-form').trigger('submit')
    await flushPromises()
    dialogButton('Send Now')!.click()
    await flushPromises()

    expect(wrapper.find('tbody').text()).toContain('Pilot starts Monday')
    expect(wrapper.find('#announcement-form [role="alert"]').text()).toContain(
      'Check Sent Announcements below before sending again.',
    )
    wrapper.unmount()
  })
})
