import { effectScope } from 'vue'
import { describe, expect, it } from 'vitest'
import { flushPromises } from '@vue/test-utils'
import {
  documentLabel,
  rejectionGroundsFor,
  toDocumentRecord,
  toExpiringRecord,
  useExpiringDocuments,
  useRejectedDocuments,
  useVerificationDocuments,
} from '@/features/documents'
import { documentPayload, installFakeDocumentServer } from '../../support/fake-document-server'

function inScope<T>(factory: () => T): T {
  return effectScope().run(factory)!
}

describe('features/documents', () => {
  it('maps server documents to readable records', () => {
    const record = toDocumentRecord(
      documentPayload({ id: 12, document_type: 'vehicle_registration', driver_name: '' }),
    )
    expect(record.ref).toBe('DOC-12')
    expect(record.docType).toBe('Vehicle papers (OR/CR)')
    expect(record.driver).toBe('rodelio@example.test')
    expect(record.vehicle).toBe('Tricycle (ABC 123)')
    expect(record.needsExpiry).toBe(true)
    expect(toDocumentRecord(documentPayload({ document_type: 'face_photo' })).needsExpiry).toBe(
      false,
    )
    expect(documentLabel('selfie_with_id')).toBe('selfie with id')
  })

  it('works out expiry status from the date and the last reminder', () => {
    const now = new Date('2026-12-15T04:00:00Z')
    const base = toDocumentRecord(documentPayload({ status: 'approved', expires_on: '2026-12-20' }))

    expect(toExpiringRecord(base, now)).toMatchObject({ daysLeft: 5, status: 'Expiring Soon' })
    expect(toExpiringRecord({ ...base, expiresOn: '2026-12-10' }, now)).toMatchObject({
      daysLeft: -5,
      status: 'Expired',
      canRemind: true,
    })
    expect(toExpiringRecord({ ...base, remindedAt: '2026-12-12T00:00:00Z' }, now)).toMatchObject({
      status: 'Reminder Sent',
      canRemind: false,
      remindedRecently: true,
    })
    expect(
      toExpiringRecord(
        { ...base, expiresOn: '2026-12-10', remindedAt: '2026-12-12T00:00:00Z' },
        now,
      ),
    ).toMatchObject({
      status: 'Expired',
      canRemind: false,
      remindedRecently: true,
    })
    expect(rejectionGroundsFor('face_photo')).not.toContain(
      'Plate number does not match the vehicle',
    )
    expect(rejectionGroundsFor('vehicle_registration')).not.toContain('Face is not clearly visible')
    expect(rejectionGroundsFor('vehicle_photo')).toContain('Vehicle is not fully visible')
    expect(toExpiringRecord({ ...base, remindedAt: '2026-12-01T00:00:00Z' }, now)).toMatchObject({
      status: 'Expiring Soon',
      canRemind: true,
    })
    expect(toExpiringRecord({ ...base, expiresOn: null }, now)).toBeNull()
  })

  it('approves with an expiry date, rejects with a reason and keeps the queue current', async () => {
    const server = installFakeDocumentServer([
      documentPayload({ id: 1 }),
      documentPayload({ id: 2, document_type: 'face_photo' }),
    ])
    const queue = inScope(() => useVerificationDocuments())
    await flushPromises()
    expect(queue.pendingDocuments.value.map((record) => record.id)).toEqual([1, 2])

    const approved = await queue.verifyDocument(queue.pendingDocuments.value[0]!, '2027-05-01')
    expect(approved).toEqual({ ok: true, message: 'Driver license approved for Rodelio Cruz.' })
    expect(server.calls.find((call) => call.method === 'PATCH')?.body).toEqual({
      status: 'approved',
      expires_on: '2027-05-01',
    })
    expect(queue.pendingDocuments.value.map((record) => record.id)).toEqual([2])

    expect(await queue.rejectDocument(queue.pendingDocuments.value[0]!, '  ')).toEqual({
      ok: false,
      error: 'Add a reason for the rejection.',
    })
    const rejected = await queue.rejectDocument(
      queue.pendingDocuments.value[0]!,
      'Face is not clearly visible',
    )
    expect(rejected.ok).toBe(true)
    expect(server.documents.get(2)?.rejection_reason).toBe('Face is not clearly visible')
    expect(queue.pendingDocuments.value).toHaveLength(0)
  })

  it('reopens rejections and reminds drivers about expiring documents', async () => {
    installFakeDocumentServer([
      documentPayload({ id: 3, status: 'rejected', rejection_reason: 'Blurry' }),
      documentPayload({ id: 4, status: 'approved', expires_on: '2026-12-20' }),
      documentPayload({ id: 5, status: 'approved', expires_on: '2026-12-22', driver_id: 40 }),
    ])
    const rejected = inScope(() => useRejectedDocuments())
    const expiring = inScope(() => useExpiringDocuments())
    await flushPromises()

    expect((await rejected.reopenDocument(rejected.rejectedDocuments.value[0]!)).ok).toBe(true)
    expect(rejected.rejectedDocuments.value).toHaveLength(0)

    expect(expiring.expiringDocuments.value).toHaveLength(2)
    expect((await expiring.sendReminder(expiring.expiringDocuments.value[0]!)).ok).toBe(true)
    expect(expiring.expiringDocuments.value[0]!.canRemind).toBe(false)
    expect(await expiring.remindAllDue()).toMatchObject({
      ok: true,
      message: 'Reminder sent to 1 driver.',
    })
  })
})
