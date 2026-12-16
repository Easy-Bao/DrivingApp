import { computed, type Ref } from 'vue'
import { HttpClientError } from '@/core'
import { submitDocumentReview } from '@/features/documents'
import {
  fetchDriverApplication,
  fetchDriverApplications,
} from '@/features/users/data/applications-api'
import { pendingDocuments, toDriverApplication } from '@/features/users/domain/applications'
import type { ApplicationDocument, DriverApplication } from '@/features/users/types'
import {
  actionFailure,
  attemptAction,
  isIsoDateExpired,
  parseIsoDateParts,
  refreshSharedLiveResources,
  useLiveResource,
  useSharedLiveResource,
  type ActionResult,
} from '@/shared'

export const APPLICATIONS_REFRESH_MS = 30_000

const MISSING = 'missing' as const
const DOCUMENT_CACHE_KEYS = [
  'driver-applications',
  'documents:pending',
  'documents:rejected',
  'documents:expiring',
] as const

type ApplicationActionResult = ActionResult<{ message: string }>

export function useDriverApplications() {
  const resource = useSharedLiveResource('driver-applications', fetchDriverApplications, {
    intervalMs: APPLICATIONS_REFRESH_MS,
    fallbackError: 'Unable to load driver applications. Check your connection and try again.',
  })
  const applications = computed<DriverApplication[]>(() =>
    (resource.data.value?.items ?? []).map(toDriverApplication),
  )
  return {
    applications,
    hasMore: computed(() => resource.data.value?.has_more ?? false),
    loaded: computed(() => resource.data.value !== null),
    loading: resource.loading,
    error: resource.error,
    refresh: resource.refresh,
  }
}

export function useDriverApplication(id: Ref<string | null>) {
  const driverId = computed(() => {
    const parsed = Number(id.value)
    return Number.isInteger(parsed) && parsed > 0 ? parsed : null
  })
  const resource = useLiveResource(
    async () => {
      if (driverId.value === null) return MISSING
      try {
        return await fetchDriverApplication(driverId.value)
      } catch (error) {
        if (error instanceof HttpClientError && error.status === 404) return MISSING
        throw error
      }
    },
    {
      intervalMs: APPLICATIONS_REFRESH_MS,
      deps: [driverId],
      fallbackError: 'Unable to load this application. Check your connection and try again.',
    },
  )
  const application = computed(() => {
    const data = resource.data.value
    return data && data !== MISSING ? toDriverApplication(data) : null
  })
  const notFound = computed(() => driverId.value === null || resource.data.value === MISSING)

  async function refreshAfterReview() {
    await Promise.all([resource.refresh(), refreshSharedLiveResources(DOCUMENT_CACHE_KEYS)])
  }

  function validateExpiryDate(document: ApplicationDocument, rawDate: string): string | null {
    if (!document.needsExpiry) return null
    const trimmed = rawDate.trim()
    if (!trimmed) return `Add the expiry date for the ${document.docType}.`
    if (!parseIsoDateParts(trimmed)) {
      return `Enter a valid expiry date for the ${document.docType}.`
    }
    if (isIsoDateExpired(trimmed)) {
      return `The ${document.docType} expiry date has already passed.`
    }
    return null
  }

  async function approveDocument(
    document: ApplicationDocument,
    expiresOn = '',
  ): Promise<ApplicationActionResult> {
    const target = application.value
    if (!target) return actionFailure('This application is no longer available.')
    if (target.accountStatus !== 'active') {
      return actionFailure(
        `This account is ${target.accountStatus}. Reactivate it before approving documents.`,
      )
    }
    const expiryError = validateExpiryDate(document, expiresOn)
    if (expiryError) return actionFailure(expiryError)
    const trimmedExpiry = expiresOn.trim()
    const attempt = await attemptAction(
      () =>
        submitDocumentReview(document.id, {
          status: 'approved',
          ...(document.needsExpiry ? { expires_on: trimmedExpiry } : {}),
        }),
      `Unable to approve the ${document.docType}. Try again.`,
    )
    if (!attempt.ok) return attempt
    await refreshAfterReview()
    const nowApproved = application.value?.status === 'Approved'
    return {
      ok: true,
      message: nowApproved
        ? `${target.applicant} is verified and can go online.`
        : `${document.docType} approved for ${target.applicant}.`,
    }
  }

  async function approveApplication(
    expiryDates: Record<number, string>,
  ): Promise<ApplicationActionResult> {
    const target = application.value
    if (!target) return actionFailure('This application is no longer available.')
    if (target.accountStatus !== 'active') {
      return actionFailure(
        `This account is ${target.accountStatus}. Reactivate it before approving this application.`,
      )
    }
    const pending = pendingDocuments(target)
    if (pending.length === 0) return actionFailure('There are no documents waiting for review.')
    for (const document of pending) {
      const expiryError = validateExpiryDate(document, expiryDates[document.id] ?? '')
      if (expiryError) return actionFailure(expiryError)
    }
    let approvedCount = 0
    for (const document of pending) {
      const attempt = await attemptAction(
        () =>
          submitDocumentReview(document.id, {
            status: 'approved',
            ...(document.needsExpiry
              ? { expires_on: (expiryDates[document.id] ?? '').trim() }
              : {}),
          }),
        `Unable to approve the ${document.docType}. Try again.`,
      )
      if (!attempt.ok) {
        await refreshAfterReview()
        if (approvedCount > 0) {
          return actionFailure(
            `${approvedCount} of ${pending.length} documents approved before an error: ${attempt.error}`,
          )
        }
        return attempt
      }
      approvedCount += 1
    }
    await refreshAfterReview()
    const nowApproved = application.value?.status === 'Approved'
    return {
      ok: true,
      message: nowApproved
        ? `${target.applicant} is verified and can go online.`
        : `Documents approved for ${target.applicant}.`,
    }
  }

  async function rejectDocument(
    document: ApplicationDocument,
    reason: string,
  ): Promise<ApplicationActionResult> {
    const target = application.value
    const trimmed = reason.trim()
    if (!target) return actionFailure('This application is no longer available.')
    if (!trimmed) return actionFailure('Add a reason for the rejection.')
    const attempt = await attemptAction(
      () => submitDocumentReview(document.id, { status: 'rejected', reason: trimmed }),
      `Unable to reject the ${document.docType}. Try again.`,
    )
    if (!attempt.ok) return attempt
    await refreshAfterReview()
    return { ok: true, message: `${document.docType} rejected. ${target.applicant} was told why.` }
  }

  return {
    application,
    notFound,
    loaded: computed(() => resource.data.value !== null),
    loading: resource.loading,
    error: resource.error,
    refresh: resource.refresh,
    approveDocument,
    approveApplication,
    rejectDocument,
  }
}
