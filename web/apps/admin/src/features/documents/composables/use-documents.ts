import { computed, onScopeDispose, ref } from 'vue'
import {
  fetchDocumentContent,
  fetchDocumentQueue,
  remindDueExpiriesRequest,
  remindExpiryRequest,
  reopenDocumentRequest,
  submitDocumentReview,
} from '@/features/documents/data/documents-api'
import { toDocumentRecord, toExpiringRecord } from '@/features/documents/domain/document-records'
import type {
  DocumentActionResult,
  DocumentView,
  DriverDocumentRecord,
  ExpiringDocumentRecord,
} from '@/features/documents/types'
import { useAuditLogs } from '@/features/settings'
import { describeLoadError, useSharedLiveResource } from '@/shared'

export const DOCUMENTS_REFRESH_MS = 30_000

function useDocumentQueue(view: DocumentView) {
  const resource = useSharedLiveResource(`documents:${view}`, () => fetchDocumentQueue(view), {
    intervalMs: DOCUMENTS_REFRESH_MS,
    fallbackError: 'Unable to load documents. Check your connection and try again.',
  })
  const documents = computed<DriverDocumentRecord[]>(() =>
    (resource.data.value?.items ?? []).map(toDocumentRecord),
  )
  const hasMore = computed(() => resource.data.value?.has_more ?? false)
  return {
    documents,
    hasMore,
    loaded: computed(() => resource.data.value !== null),
    loading: resource.loading,
    error: resource.error,
    refresh: resource.refresh,
  }
}

async function runAction(
  action: () => Promise<unknown>,
  message: string,
  fallback: string,
): Promise<DocumentActionResult> {
  try {
    await action()
    return { ok: true, message }
  } catch (error) {
    return { ok: false, error: describeLoadError(error, fallback) }
  }
}

export function useVerificationDocuments() {
  const queue = useDocumentQueue('pending')
  const { appendAuditLog } = useAuditLogs()

  async function verifyDocument(
    record: DriverDocumentRecord,
    expiresOn: string,
  ): Promise<DocumentActionResult> {
    const result = await runAction(
      () =>
        submitDocumentReview(record.id, {
          status: 'approved',
          ...(expiresOn ? { expires_on: expiresOn } : {}),
        }),
      `${record.docType} approved for ${record.driver}.`,
      'Unable to approve this document. Try again.',
    )
    if (result.ok) {
      appendAuditLog({
        action: 'DOCUMENT_APPROVED',
        targetEntity: `${record.ref} · ${record.driver}`,
        payload: { docType: record.docType, expiresOn: expiresOn || 'none' },
        severity: 'Info',
      })
      await queue.refresh()
    }
    return result
  }

  async function rejectDocument(
    record: DriverDocumentRecord,
    reason: string,
  ): Promise<DocumentActionResult> {
    const trimmed = reason.trim()
    if (!trimmed) return { ok: false, error: 'Add a reason for the rejection.' }
    const result = await runAction(
      () => submitDocumentReview(record.id, { status: 'rejected', reason: trimmed }),
      `${record.docType} rejected. ${record.driver} was told why.`,
      'Unable to reject this document. Try again.',
    )
    if (result.ok) {
      appendAuditLog({
        action: 'DOCUMENT_REJECTED',
        targetEntity: `${record.ref} · ${record.driver}`,
        payload: { docType: record.docType, reason: trimmed },
        severity: 'Warning',
      })
      await queue.refresh()
    }
    return result
  }

  return {
    pendingDocs: queue.documents,
    hasMore: queue.hasMore,
    loaded: queue.loaded,
    loading: queue.loading,
    error: queue.error,
    refresh: queue.refresh,
    verifyDocument,
    rejectDocument,
  }
}

export function useExpiringDocuments() {
  const queue = useDocumentQueue('expiring')
  const { appendAuditLog } = useAuditLogs()
  const expiringDocs = computed<ExpiringDocumentRecord[]>(() =>
    queue.documents.value
      .map((record) => toExpiringRecord(record))
      .filter((record): record is ExpiringDocumentRecord => record !== null),
  )

  async function sendReminder(record: ExpiringDocumentRecord): Promise<DocumentActionResult> {
    const result = await runAction(
      () => remindExpiryRequest(record.id),
      `Reminder sent to ${record.driver}.`,
      'Unable to send the reminder. Try again.',
    )
    if (result.ok) {
      appendAuditLog({
        action: 'EXPIRY_REMINDER_SENT',
        targetEntity: `${record.ref} · ${record.driver}`,
        payload: { docType: record.docType, expiryDate: record.expiresOn },
        severity: 'Info',
      })
      await queue.refresh()
    }
    return result
  }

  async function remindAllDue(): Promise<DocumentActionResult> {
    try {
      const { reminded } = await remindDueExpiriesRequest()
      appendAuditLog({
        action: 'EXPIRY_REMINDER_BROADCAST',
        targetEntity: `Expiring documents (${reminded} drivers)`,
        payload: { notifiedCount: reminded },
        severity: 'Info',
      })
      await queue.refresh()
      return {
        ok: true,
        count: reminded,
        message:
          reminded === 0
            ? 'Everyone due has already been reminded this week.'
            : `Reminder sent to ${reminded} ${reminded === 1 ? 'driver' : 'drivers'}.`,
      }
    } catch (error) {
      return { ok: false, error: describeLoadError(error, 'Unable to send reminders. Try again.') }
    }
  }

  return {
    expiringDocs,
    hasMore: queue.hasMore,
    loaded: queue.loaded,
    loading: queue.loading,
    error: queue.error,
    refresh: queue.refresh,
    sendReminder,
    remindAllDue,
  }
}

export function useRejectedDocuments() {
  const queue = useDocumentQueue('rejected')
  const { appendAuditLog } = useAuditLogs()

  async function reopenDocument(record: DriverDocumentRecord): Promise<DocumentActionResult> {
    const result = await runAction(
      () => reopenDocumentRequest(record.id),
      `${record.ref} is back in the verification queue.`,
      'Unable to reopen this document. Try again.',
    )
    if (result.ok) {
      appendAuditLog({
        action: 'DOCUMENT_REOPENED',
        targetEntity: `${record.ref} · ${record.driver}`,
        payload: { docType: record.docType, status: 'Pending Review' },
        severity: 'Info',
      })
      await queue.refresh()
    }
    return result
  }

  return {
    rejectedDocs: queue.documents,
    hasMore: queue.hasMore,
    loaded: queue.loaded,
    loading: queue.loading,
    error: queue.error,
    refresh: queue.refresh,
    reopenDocument,
  }
}

export function useDocumentContent() {
  const url = ref<string | null>(null)
  const loading = ref(false)
  const error = ref<string | null>(null)
  let requestId = 0

  function release() {
    requestId += 1
    if (url.value) URL.revokeObjectURL(url.value)
    url.value = null
    loading.value = false
    error.value = null
  }

  async function open(id: number) {
    release()
    const current = requestId
    loading.value = true
    try {
      const blob = await fetchDocumentContent(id)
      if (current !== requestId) return
      url.value = URL.createObjectURL(blob)
    } catch {
      if (current !== requestId) return
      error.value = 'Unable to open this document. Try again.'
    } finally {
      if (current === requestId) loading.value = false
    }
  }

  onScopeDispose(release)

  return { url, loading, error, open, release }
}
