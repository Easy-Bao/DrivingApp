import { describe, expect, it } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import TopUpsPage from '@/features/credits/pages/TopUpsPage.vue'
import { installFakeCreditsServer, topUpPayload } from '../../../support/fake-credits-server'

function button(text: string) {
  return Array.from(document.body.querySelectorAll('button')).find(
    (candidate) => candidate.textContent?.trim() === text,
  ) as HTMLButtonElement | undefined
}

describe('TopUpsPage', () => {
  it('shows the screenshot and adds credits only after both checks', async () => {
    const server = installFakeCreditsServer()
    const wrapper = mount(TopUpsPage, { attachTo: document.body })
    await flushPromises()

    expect(wrapper.text()).toContain('TU-ABCD2345')
    expect(wrapper.text()).toContain('Rodelio Cruz')
    expect(wrapper.text()).toContain('₱168.00')
    expect(wrapper.text()).toContain('BDO-778')
    expect(server.calls[0]?.search.get('status')).toBe('pending')

    button('Review')!.click()
    await flushPromises()
    expect(server.calls.some((call) => call.path === '/v1/admin/credits/top-ups/5/proof')).toBe(
      true,
    )
    expect(document.body.querySelector('img[alt="Payment screenshot for TU-ABCD2345"]')).not.toBe(
      null,
    )
    expect(document.body.querySelector('button[aria-label="Zoom in"]')).not.toBe(null)
    expect(document.body.textContent).toContain('After approval:')

    expect(button('Approve and Add Credits')!.disabled).toBe(true)
    const checkboxes = Array.from(
      document.body.querySelectorAll<HTMLInputElement>('[role="dialog"] input[type="checkbox"]'),
    )
    expect(checkboxes).toHaveLength(2)
    for (const box of checkboxes) {
      box.checked = true
      box.dispatchEvent(new Event('change'))
    }
    await flushPromises()
    button('Approve and Add Credits')!.click()
    await flushPromises()

    expect(server.state.topUps.get(5)?.status).toBe('approved')
    expect(wrapper.text()).toContain('TU-ABCD2345 approved. 200 credits were added.')
    expect(wrapper.text()).toContain('No top-ups waiting for review')
    wrapper.unmount()
  })

  it('needs a reason before rejecting', async () => {
    const server = installFakeCreditsServer([topUpPayload({ id: 8, reference: 'TU-WXYZ2345' })])
    const wrapper = mount(TopUpsPage, { attachTo: document.body })
    await flushPromises()

    button('Review')!.click()
    await flushPromises()
    button('Reject Top-up')!.click()
    await flushPromises()
    expect(button('Confirm Rejection')!.disabled).toBe(true)

    const note = document.body.querySelector<HTMLTextAreaElement>('#top-up-rejection-note')!
    note.value = 'The transfer has not arrived'
    note.dispatchEvent(new Event('input'))
    await flushPromises()
    button('Confirm Rejection')!.click()
    await flushPromises()

    expect(server.state.topUps.get(8)).toMatchObject({
      status: 'rejected',
      rejection_reason: 'The transfer has not arrived',
    })
    expect(wrapper.text()).toContain('TU-WXYZ2345 rejected. The driver was told why.')

    button('Rejected')!.click()
    await flushPromises()
    expect(wrapper.text()).toContain('TU-WXYZ2345')
    expect(wrapper.text()).toContain('The transfer has not arrived')
    expect(wrapper.text()).toContain('Ops Admin')
    expect(
      wrapper.findAll('a').some((link) => link.attributes('href') === '/payments/top-up-history'),
    ).toBe(true)
    wrapper.unmount()
  })
})
