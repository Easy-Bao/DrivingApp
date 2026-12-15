import { effectScope } from 'vue'
import { describe, expect, it } from 'vitest'
import { flushPromises } from '@vue/test-utils'
import {
  documentLabel,
  toDocumentRecord,
  toExpiringRecord,
  useExpiringDocuments,
  useRejectedDocuments,
  useVerificationDocuments,
} from '@/features/documents'
import { useAuditLogs } from '@/features/settings'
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
    expect(record.vehicle).toBe('Tricycle · ABC 123')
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
    })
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
    expect(queue.pendingDocs.value.map((record) => record.id)).toEqual([1, 2])

    const approved = await queue.verifyDocument(queue.pendingDocs.value[0]!, '2027-05-01')
    expect(approved).toEqual({ ok: true, message: 'Driver license approved for Rodelio Cruz.' })
    expect(server.calls.find((call) => call.method === 'PATCH')?.body).toEqual({
      status: 'approved',
      expires_on: '2027-05-01',
    })
    expect(queue.pendingDocs.value.map((record) => record.id)).toEqual([2])

    expect(await queue.rejectDocument(queue.pendingDocs.value[0]!, '  ')).toEqual({
      ok: false,
      error: 'Add a reason for the rejection.',
    })
    const rejected = await queue.rejectDocument(
      queue.pendingDocs.value[0]!,
      'Face is not clearly visible',
    )
    expect(rejected.ok).toBe(true)
    expect(server.documents.get(2)?.rejection_reason).toBe('Face is not clearly visible')
    expect(queue.pendingDocs.value).toHaveLength(0)

    const actions = useAuditLogs().logs.value.map((entry) => entry.action)
    expect(actions).toContain('DOCUMENT_APPROVED')
    expect(actions).toContain('DOCUMENT_REJECTED')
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

    expect((await rejected.reopenDocument(rejected.rejectedDocs.value[0]!)).ok).toBe(true)
    expect(rejected.rejectedDocs.value).toHaveLength(0)

    expect(expiring.expiringDocs.value).toHaveLength(2)
    expect((await expiring.sendReminder(expiring.expiringDocs.value[0]!)).ok).toBe(true)
    expect(expiring.expiringDocs.value[0]!.canRemind).toBe(false)
    expect(await expiring.remindAllDue()).toMatchObject({
      ok: true,
      count: 1,
      message: 'Reminder sent to 1 driver.',
    })
  })
})
