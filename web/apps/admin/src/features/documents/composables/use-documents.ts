import { computed, onScopeDispose, ref } from 'vue'
import {
  fetchDocumentContent,
  fetchDocumentQueue,
  sendDueExpiryReminders,
  sendExpiryReminder,
  requestDocumentReopen,
  submitDocumentReview,
} from '@/features/documents/data/documents-api'
import { toDocumentRecord, toExpiringRecord } from '@/features/documents/domain/document-records'
import type {
  DocumentView,
  DriverDocumentRecord,
  ExpiringDocumentRecord,
} from '@/features/documents/types'
import {
  actionFailure,
  attemptAction,
  describeError,
  refreshSharedLiveResources,
  useSharedLiveResource,
  type ActionResult,
} from '@/shared'

export const DOCUMENTS_REFRESH_MS = 30_000

const RELATED_DOCUMENT_CACHES = [
  'documents:pending',
  'documents:rejected',
  'documents:expiring',
  'driver-applications',
] as const

async function refreshDocumentCaches() {
  await refreshSharedLiveResources(RELATED_DOCUMENT_CACHES)
}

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

type DocumentActionResult = ActionResult<{ message: string }>

async function runDocumentAction(
  task: () => Promise<unknown>,
  successMessage: string,
  fallbackError: string,
): Promise<DocumentActionResult> {
  const attempt = await attemptAction(task, fallbackError)
  return attempt.ok ? { ok: true, message: successMessage } : attempt
}

export function useVerificationDocuments() {
  const queue = useDocumentQueue('pending')

  async function verifyDocument(
    record: DriverDocumentRecord,
    expiresOn: string,
  ): Promise<DocumentActionResult> {
    const result = await runDocumentAction(
      () =>
        submitDocumentReview(record.id, {
          status: 'approved',
          ...(expiresOn ? { expires_on: expiresOn } : {}),
        }),
      `${record.docType} approved for ${record.driver}.`,
      'Unable to approve this document. Try again.',
    )
    if (result.ok) {
      await refreshDocumentCaches()
    }
    return result
  }

  async function rejectDocument(
    record: DriverDocumentRecord,
    reason: string,
  ): Promise<DocumentActionResult> {
    const trimmed = reason.trim()
    if (!trimmed) return actionFailure('Add a reason for the rejection.')
    const result = await runDocumentAction(
      () => submitDocumentReview(record.id, { status: 'rejected', reason: trimmed }),
      `${record.docType} rejected. ${record.driver} was told why.`,
      'Unable to reject this document. Try again.',
    )
    if (result.ok) {
      await refreshDocumentCaches()
    }
    return result
  }

  return {
    pendingDocuments: queue.documents,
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
  const expiringDocuments = computed<ExpiringDocumentRecord[]>(() =>
    queue.documents.value
      .map((record) => toExpiringRecord(record))
      .filter((record): record is ExpiringDocumentRecord => record !== null),
  )

  async function sendReminder(record: ExpiringDocumentRecord): Promise<DocumentActionResult> {
    const result = await runDocumentAction(
      () => sendExpiryReminder(record.id),
      `Reminder sent to ${record.driver}.`,
      'Unable to send the reminder. Try again.',
    )
    if (result.ok) {
      await refreshDocumentCaches()
    }
    return result
  }

  async function remindAllDue(): Promise<DocumentActionResult> {
    const attempt = await attemptAction(
      sendDueExpiryReminders,
      'Unable to send reminders. Try again.',
    )
    if (!attempt.ok) return attempt
    await refreshDocumentCaches()
    const { reminded } = attempt.value
    return {
      ok: true,
      message:
        reminded === 0
          ? 'Everyone due has already been reminded this week.'
          : `Reminder sent to ${reminded} ${reminded === 1 ? 'driver' : 'drivers'}.`,
    }
  }

  return {
    expiringDocuments,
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

  async function reopenDocument(record: DriverDocumentRecord): Promise<DocumentActionResult> {
    const result = await runDocumentAction(
      () => requestDocumentReopen(record.id),
      `${record.ref} is back in the verification queue.`,
      'Unable to reopen this document. Try again.',
    )
    if (result.ok) {
      await refreshDocumentCaches()
    }
    return result
  }

  return {
    rejectedDocuments: queue.documents,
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
    } catch (cause) {
      if (current !== requestId) return
      error.value = describeError(cause, 'Unable to open this document. Try again.')
    } finally {
      if (current === requestId) loading.value = false
    }
  }

  onScopeDispose(release)

  return { url, loading, error, open, release }
}
