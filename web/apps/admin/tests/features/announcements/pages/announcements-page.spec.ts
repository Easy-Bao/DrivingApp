import { describe, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import AnnouncementsPage from '@/features/announcements/pages/AnnouncementsPage.vue'
import type { AnnouncementPayload } from '@/features/announcements/data/announcements-api'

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
    expect(wrapper.find('#announcement-title-error').text()).toBe('Write a title.')
    expect(wrapper.find('#announcement-body-error').text()).toBe('Write a message.')
    expect(wrapper.find('#announcement-title').attributes('aria-invalid')).toBe('true')
    expect(wrapper.find('#announcement-body').attributes('aria-invalid')).toBe('true')
    expect(dialogButton('Send Now')).toBeUndefined()

    await wrapper.find('input[value="everyone"]').setValue(true)
    await fill(wrapper, '  Pilot starts Monday ', 'Please update the app before 8 AM.')
    await wrapper.find('#announcement-form').trigger('submit')
    expect(document.body.textContent).toContain('every active driver and rider')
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

  it('warns on a lost reply and reuses the send key when retrying the same draft', async () => {
    const sent = new Map<string | null, AnnouncementPayload>()
    const keys: Array<string | null> = []
    const json = (body: unknown, status = 200) =>
      new Response(JSON.stringify(body), {
        status,
        headers: { 'Content-Type': 'application/json' },
      })
    vi.stubGlobal(
      'fetch',
      vi.fn(async (_input: RequestInfo | URL, init?: RequestInit) => {
        if (init?.method === 'POST') {
          const key = new Headers(init.headers).get('Idempotency-Key')
          keys.push(key)
          const previous = sent.get(key)
          if (previous) return json(previous, 201)
          const created = {
            ...JSON.parse(String(init.body)),
            id: sent.size + 1,
            recipient_count: 3,
            sent_by_name: 'Ops Admin',
            created_at: '2026-12-21T04:00:00Z',
          }
          sent.set(key, created)
          if (keys.length === 1) throw new TypeError('Failed to fetch')
          return json(created, 201)
        }
        return json({ items: [...sent.values()] })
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

    await wrapper.find('#announcement-form').trigger('submit')
    dialogButton('Send Now')!.click()
    await flushPromises()
    expect(keys[0]).toBeTruthy()
    expect(keys[1]).toBe(keys[0])
    expect(sent.size).toBe(1)
    expect(wrapper.text()).toContain('Added to 3 inboxes.')

    await fill(wrapper, 'Pilot starts Monday', 'Update the app.')
    await wrapper.find('#announcement-form').trigger('submit')
    dialogButton('Send Now')!.click()
    await flushPromises()
    expect(keys[2]).not.toBe(keys[0])
    expect(sent.size).toBe(2)
    wrapper.unmount()
  })
})
