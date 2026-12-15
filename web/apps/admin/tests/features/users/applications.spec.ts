import { effectScope, ref } from 'vue'
import { beforeEach, describe, expect, it } from 'vitest'
import { flushPromises } from '@vue/test-utils'
import { resetSettingsForTesting, useAuditLogs } from '@/features/settings'
import { toDriverApplication, useDriverApplication } from '@/features/users'
import {
  applicationDocument,
  applicationPayload,
  installFakeApplicationServer,
} from '../../support/fake-application-server'

describe('driver applications', () => {
  beforeEach(() => {
    resetSettingsForTesting()
  })

  it('maps applications into the three required document slots', () => {
    const application = toDriverApplication(
      applicationPayload({
        status: 'incomplete',
        documents: [
          applicationDocument(1, 'driver_license', 'approved', { expires_on: '2029-01-01' }),
        ],
      }),
    )
    expect(application.ref).toBe('DRV-32')
    expect(application.status).toBe('Incomplete')
    expect(application.slots.map((slot) => [slot.docType, slot.document?.status ?? null])).toEqual([
      ['Driver license', 'approved'],
      ['Vehicle papers (OR/CR)', null],
      ['Face photo', null],
    ])
    expect(application.approvedCount).toBe(1)
  })

  it('approves every pending document with expiry dates and rejects with a reason', async () => {
    const server = installFakeApplicationServer([
      applicationPayload(),
      applicationPayload({
        driver_id: 40,
        name: 'Gregorio Pascua',
        documents: [
          applicationDocument(11, 'driver_license'),
          applicationDocument(12, 'vehicle_registration'),
          applicationDocument(13, 'face_photo'),
        ],
      }),
    ])
    const id = ref<string | null>('32')
    const detail = effectScope().run(() => useDriverApplication(id))!
    await flushPromises()
    expect(detail.application.value?.applicant).toBe('Brandon Lee')

    expect(await detail.approveApplication({ 1: '2029-08-15' })).toEqual({
      ok: false,
      error: 'Add the expiry date for the Vehicle papers (OR/CR).',
    })
    expect(server.reviews).toHaveLength(0)

    const approved = await detail.approveApplication({ 1: '2029-08-15', 2: '2027-03-01' })
    expect(approved).toEqual({ ok: true, message: 'Brandon Lee is verified and can go online.' })
    expect(server.reviews.map((review) => review.body)).toEqual([
      { status: 'approved', expires_on: '2029-08-15' },
      { status: 'approved', expires_on: '2027-03-01' },
      { status: 'approved' },
    ])
    expect(detail.application.value?.status).toBe('Approved')
    expect(useAuditLogs().logs.value[0]?.action).toBe('DRIVER_APPLICATION_APPROVED')

    id.value = '40'
    await flushPromises()
    const face = detail.application.value!.slots[2]!.document!
    expect((await detail.rejectDocument(face, ' ')).ok).toBe(false)
    expect(await detail.rejectDocument(face, 'Face is not clearly visible')).toEqual({
      ok: true,
      message: 'Face photo rejected. Gregorio Pascua was told why.',
    })
    expect(detail.application.value?.status).toBe('Needs Re-upload')

    id.value = '999'
    await flushPromises()
    expect(detail.notFound.value).toBe(true)
  })
})
