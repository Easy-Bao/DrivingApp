import { describe, expect, it } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import TopUpPaymentPage from '@/features/credits/pages/TopUpPaymentPage.vue'
import { installFakeCreditsServer } from '../../../support/fake-credits-server'

function saveButton(wrapper: ReturnType<typeof mount>) {
  return wrapper.findAll('button').find((item) => item.text().includes('Save Payment Details'))!
}

describe('TopUpPaymentPage', () => {
  it('asks for every detail and a QR code before drivers can top up', async () => {
    const server = installFakeCreditsServer([], null)
    const wrapper = mount(TopUpPaymentPage)
    await flushPromises()

    expect(wrapper.text()).toContain('Drivers cannot top up until you add the bank details')
    await wrapper.find('form').trigger('submit')
    expect(wrapper.find('#top-up-bank-name-error').text()).toBe('Enter the bank name.')
    expect(wrapper.find('#top-up-account-name-error').text()).toBe('Enter the account name.')
    expect(wrapper.find('#top-up-account-number-error').text()).toBe('Enter the account number.')
    expect(wrapper.find('#top-up-qr-help').text()).toBe('Upload a QR code image.')

    await wrapper.find('#top-up-bank-name').setValue('BDO')
    await wrapper.find('#top-up-account-name').setValue('Drive Ops')
    await wrapper.find('#top-up-account-number').setValue('0012 3456')
    expect(saveButton(wrapper).attributes('disabled')).toBeDefined()

    const file = new File(['png'], 'qr.png', { type: 'image/png' })
    const input = wrapper.find('#top-up-qr-code')
    Object.defineProperty(input.element, 'files', { value: [file] })
    await input.trigger('change')
    expect(saveButton(wrapper).attributes('disabled')).toBeUndefined()

    await wrapper.find('form').trigger('submit')
    await flushPromises()

    const save = server.calls.find((call) => call.method === 'PUT')
    expect(save?.body).toMatchObject({
      bank_name: 'BDO',
      account_name: 'Drive Ops',
      account_number: '0012 3456',
    })
    expect((save?.body as Record<string, unknown>).qr_code).toBeInstanceOf(File)
    expect(wrapper.text()).toContain('Payment details saved.')
    expect(wrapper.text()).toContain('Last changed by Ops Admin')
    expect(wrapper.text()).not.toContain('Drivers cannot top up')
  })

  it('refuses files that are not PNG or JPEG', async () => {
    installFakeCreditsServer()
    const wrapper = mount(TopUpPaymentPage)
    await flushPromises()

    expect((wrapper.find('#top-up-bank-name').element as HTMLInputElement).value).toBe('BDO')
    const input = wrapper.find('#top-up-qr-code')
    Object.defineProperty(input.element, 'files', {
      value: [new File(['%PDF'], 'qr.pdf', { type: 'application/pdf' })],
    })
    await input.trigger('change')

    expect(wrapper.text()).toContain('Choose a PNG or JPEG image.')
    expect(saveButton(wrapper).attributes('disabled')).toBeDefined()
  })

  it('rejects empty files and confirms before overwriting live payment details', async () => {
    const server = installFakeCreditsServer()
    const wrapper = mount(TopUpPaymentPage, { attachTo: document.body })
    await flushPromises()

    const input = wrapper.find('#top-up-qr-code')
    Object.defineProperty(input.element, 'files', {
      value: [new File([], 'empty.png', { type: 'image/png' })],
      configurable: true,
    })
    await input.trigger('change')
    expect(wrapper.text()).toContain('The selected file is empty.')

    await wrapper.find('#top-up-bank-name').setValue('BPI')
    await wrapper.find('form').trigger('submit')
    await flushPromises()

    expect(document.body.textContent).toContain('Update live top-up payment details?')
    expect(server.calls.some((call) => call.method === 'PUT')).toBe(false)

    const confirmBtn = Array.from(document.body.querySelectorAll('button')).find(
      (btn) => btn.textContent?.trim() === 'Save changes',
    ) as HTMLButtonElement | undefined
    expect(confirmBtn).toBeDefined()
    confirmBtn!.click()
    await flushPromises()

    expect(server.calls.some((call) => call.method === 'PUT')).toBe(true)
    expect(wrapper.text()).toContain('Payment details saved.')
    wrapper.unmount()
  })
})
