import { describe, expect, it } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import RejectedDocumentsPage from '@/features/documents/pages/RejectedDocumentsPage.vue'
import { documentPayload, installFakeDocumentServer } from '../../../support/fake-document-server'

function button(wrapper: ReturnType<typeof mount>, text: string) {
  return wrapper.findAll('button').find((candidate) => candidate.text().includes(text))
}

describe('RejectedDocumentsPage', () => {
  it('shows the reason and reviewer and reopens a rejection for review', async () => {
    const server = installFakeDocumentServer([
      documentPayload({
        id: 3,
        status: 'rejected',
        rejection_reason: 'Photo is blurry or hard to read',
        reviewer_name: 'Ops Admin',
        reviewed_at: '2026-12-14T03:00:00Z',
      }),
      documentPayload({
        id: 4,
        status: 'rejected',
        rejection_reason: 'Vehicle details changed.',
        document_type: 'vehicle_registration',
        replaced: true,
      }),
    ])
    const wrapper = mount(RejectedDocumentsPage)
    await flushPromises()

    expect(wrapper.text()).toContain('Photo is blurry or hard to read')
    expect(wrapper.text()).toContain('Ops Admin')
    expect(wrapper.text()).toContain('Automatic')
    expect(wrapper.text()).toContain('Resubmitted')
    expect(wrapper.text()).toContain('Awaiting Upload')

    const inspectButtons = wrapper.findAll('button').filter((b) => b.text() === 'Inspect')
    await inspectButtons[1]!.trigger('click')
    expect(wrapper.text()).toContain('The driver has uploaded a newer copy.')
    expect(button(wrapper, 'Reopen for Verification')).toBeUndefined()
    await button(wrapper, 'Close')!.trigger('click')

    await inspectButtons[0]!.trigger('click')
    await button(wrapper, 'Reopen for Verification')!.trigger('click')
    await flushPromises()

    expect(server.documents.get(3)?.status).toBe('pending')
    expect(wrapper.text()).toContain('DOC-3 is back in the verification queue.')
    expect(wrapper.text()).not.toContain('Photo is blurry or hard to read')
  })

  it('previews rejected files and hides reopen on automatic vehicle-change invalidations', async () => {
    installFakeDocumentServer([
      documentPayload({
        id: 11,
        status: 'rejected',
        rejection_reason: 'Vehicle details changed.',
        reviewer_name: '',
        document_type: 'vehicle_registration',
        replaced: false,
      }),
    ])
    const wrapper = mount(RejectedDocumentsPage)
    await flushPromises()

    await button(wrapper, 'Inspect')!.trigger('click')
    await flushPromises()

    expect(wrapper.find('img[alt="Vehicle papers (OR/CR) from Rodelio Cruz"]').exists()).toBe(true)
    expect(button(wrapper, 'Reopen for Verification')).toBeUndefined()
    expect(wrapper.text()).toContain('Invalidated automatically when vehicle details changed.')
  })
})
