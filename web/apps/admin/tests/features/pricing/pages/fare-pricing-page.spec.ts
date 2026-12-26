import { describe, expect, it } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import FarePricingPage from '@/features/pricing/pages/FarePricingPage.vue'
import { installFakePricingServer, pricingPayload } from '../../../support/fake-pricing-server'

function button(wrapper: ReturnType<typeof mount>, label: string) {
  return wrapper.findAll('button').find((item) => item.text() === label)
}

function dialogButton(label: string) {
  return Array.from(document.body.querySelectorAll('button')).find(
    (item) => item.textContent?.trim() === label && item.closest('[role="dialog"]'),
  ) as HTMLButtonElement | undefined
}

describe('config/fare-pricing page', () => {
  it('shows live prices and timings, then saves new prices after confirming', async () => {
    const server = installFakePricingServer()
    const wrapper = mount(FarePricingPage, { attachTo: document.body })
    await flushPromises()

    expect(wrapper.text()).toContain('Using the default prices.')
    expect(wrapper.text()).toContain('₱26.00')
    expect(wrapper.text()).toContain('90 seconds')
    expect(wrapper.text()).toContain('5 minutes')
    expect(wrapper.text()).toContain('Asia/Manila')
    expect(button(wrapper, 'Save Prices')!.attributes('disabled')).toBeDefined()

    await wrapper.find('#pricing-baseFarePhp').setValue('25')
    await wrapper.find('#pricing-commissionPercent').setValue('12')
    expect(wrapper.text()).toContain('You have unsaved changes.')
    expect(wrapper.text()).toContain('₱31.00')

    await wrapper.find('form').trigger('submit')
    await flushPromises()
    expect(document.body.textContent).toContain('₱25.00 base fare and 12% commission')
    dialogButton('Save Prices')!.click()
    await flushPromises()

    const save = server.requests.find((request) => request.method === 'PUT')
    expect(save?.body).toMatchObject({ base_fare: 2500, commission_bps: 1200, per_kilometer: 300 })
    expect(wrapper.text()).toContain('Prices saved. New trips use them now.')
    expect(wrapper.text()).toContain('Last changed by Ops Admin')
    expect(wrapper.text()).toContain('No changes.')
    wrapper.unmount()
  })

  it('blocks invalid prices and shows a save error', async () => {
    const server = installFakePricingServer(
      pricingPayload({ customized: true, updated_by_name: 'Finance' }),
    )
    server.state.failSave = true
    const wrapper = mount(FarePricingPage, { attachTo: document.body })
    await flushPromises()

    await wrapper.find('#pricing-discountPhp').setValue('30')
    await wrapper.find('#pricing-commissionPercent').setValue('80')
    expect(wrapper.find('#pricing-discountPhp-error').text()).toBe(
      'Discount must be at least ₱0 and below the base fare.',
    )
    expect(wrapper.find('#pricing-commissionPercent-error').text()).toBe(
      'Commission must be between 0% and 50%.',
    )
    expect(wrapper.find('#pricing-discountPhp').attributes('aria-invalid')).toBe('true')
    expect(wrapper.find('#pricing-commissionPercent').attributes('aria-invalid')).toBe('true')
    expect(button(wrapper, 'Save Prices')!.attributes('disabled')).toBeDefined()

    await button(wrapper, 'Undo Changes')!.trigger('click')
    await wrapper.find('#pricing-perKilometerPhp').setValue('4')
    await wrapper.find('form').trigger('submit')
    await flushPromises()
    dialogButton('Save Prices')!.click()
    await flushPromises()

    expect(wrapper.text()).toContain('Commission must be between 0% and 50%.')
    expect(wrapper.text()).toContain('You have unsaved changes.')
    wrapper.unmount()
  })
})
