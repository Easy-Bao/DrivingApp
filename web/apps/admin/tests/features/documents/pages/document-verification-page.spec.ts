import { describe, expect, it } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import DocumentVerificationPage from '@/features/documents/pages/DocumentVerificationPage.vue'
import { documentPayload, installFakeDocumentServer } from '../../../support/fake-document-server'

function button(wrapper: ReturnType<typeof mount>, text: string) {
  return wrapper.findAll('button').find((candidate) => candidate.text().includes(text))
}

describe('DocumentVerificationPage', () => {
  it('shows the uploaded file and needs the checks and an expiry date before approving', async () => {
    const server = installFakeDocumentServer([documentPayload({ id: 7 })])
    const wrapper = mount(DocumentVerificationPage)
    await flushPromises()

    expect(wrapper.text()).toContain('DOC-7')
    expect(wrapper.text()).toContain('Rodelio Cruz')
    expect(wrapper.text()).toContain('Tricycle (ABC 123)')

    await button(wrapper, 'Review Document')!.trigger('click')
    await flushPromises()
    expect(server.calls.some((call) => call.path === '/v1/admin/documents/7/content')).toBe(true)
    expect(wrapper.find('img[alt="Driver license from Rodelio Cruz"]').attributes('src')).toBe(
      'blob:mock-object-url',
    )

    expect(button(wrapper, 'Approve Document')!.attributes('disabled')).toBeDefined()
    const checkboxes = wrapper.findAll('input[type="checkbox"]')
    expect(checkboxes).toHaveLength(3)
    for (const box of checkboxes) await box.setValue(true)
    expect(button(wrapper, 'Approve Document')!.attributes('disabled')).toBeDefined()

    await wrapper.find('#document-expiry').trigger('blur')
    expect(wrapper.find('#document-expiry-error').text()).toBe('Enter the expiry date.')
    expect(wrapper.find('#document-expiry').attributes('aria-invalid')).toBe('true')

    await wrapper.find('#document-expiry').setValue('2020-01-01')
    expect(wrapper.text()).toContain('Expiry date cannot be in the past.')
    expect(button(wrapper, 'Approve Document')!.attributes('disabled')).toBeDefined()

    await wrapper.find('#document-expiry').setValue('2027-08-15')
    expect(button(wrapper, 'Approve Document')!.attributes('disabled')).toBeUndefined()
    expect(wrapper.find('button[aria-label="Rotate right"]').exists()).toBe(true)
    await button(wrapper, 'Approve Document')!.trigger('click')
    await flushPromises()

    expect(server.documents.get(7)).toMatchObject({ status: 'approved', expires_on: '2027-08-15' })
    expect(wrapper.text()).toContain('Driver license approved for Rodelio Cruz.')
    expect(wrapper.text()).toContain('No documents awaiting verification')
  })

  it('needs a reason to reject and sends it with any extra details', async () => {
    const server = installFakeDocumentServer([
      documentPayload({ id: 8, document_type: 'face_photo', content_type: 'image/jpeg' }),
    ])
    const wrapper = mount(DocumentVerificationPage)
    await flushPromises()

    await button(wrapper, 'Review Document')!.trigger('click')
    await flushPromises()
    expect(wrapper.find('#document-expiry').exists()).toBe(false)

    await button(wrapper, 'Reject Document')!.trigger('click')
    expect(button(wrapper, 'Confirm Rejection')!.attributes('disabled')).toBeDefined()

    await wrapper.find('#rejection-note').trigger('blur')
    expect(wrapper.find('#document-rejection-error').text()).toBe('Choose a reason or add details.')

    await wrapper.find('#rejection-note').setValue('Remove sunglasses')
    await button(wrapper, 'Confirm Rejection')!.trigger('click')
    await flushPromises()

    expect(server.documents.get(8)).toMatchObject({
      status: 'rejected',
      rejection_reason: 'Remove sunglasses',
    })
    expect(wrapper.text()).toContain('Face photo rejected. Rodelio Cruz was told why.')
  })

  it('explains a failed load and retries', async () => {
    const wrapper = mount(DocumentVerificationPage)
    await flushPromises()
    expect(wrapper.find('[role="alert"]').text()).toContain('Offline in tests.')

    installFakeDocumentServer([documentPayload({ id: 9 })])
    await button(wrapper, 'Try again')!.trigger('click')
    await flushPromises()
    expect(wrapper.find('[role="alert"]').exists()).toBe(false)
    expect(wrapper.text()).toContain('DOC-9')
  })
})
