import { computed, type Ref } from 'vue'
import { HttpClientError } from '@/core'
import { submitDocumentReview } from '@/features/documents'
import { useAuditLogs } from '@/features/settings'
import {
  fetchDriverApplication,
  fetchDriverApplications,
} from '@/features/users/data/applications-api'
import { pendingDocuments, toDriverApplication } from '@/features/users/domain/applications'
import type {
  ApplicationDocument,
  DriverApplication,
  UserActionResult,
} from '@/features/users/types'
import { describeLoadError, useLiveResource, useSharedLiveResource } from '@/shared'

export const APPLICATIONS_REFRESH_MS = 30_000

const MISSING = 'missing' as const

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
  const list = useDriverApplications()
  const { appendAuditLog } = useAuditLogs()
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

  async function afterChange() {
    await Promise.all([resource.refresh(), list.refresh()])
  }

  async function approveApplication(
    expiryDates: Record<number, string>,
  ): Promise<UserActionResult> {
    const target = application.value
    if (!target) return { ok: false, error: 'This application is no longer available.' }
    const pending = pendingDocuments(target)
    if (pending.length === 0) {
      return { ok: false, error: 'There are no documents waiting for review.' }
    }
    const missing = pending.find((document) => document.needsExpiry && !expiryDates[document.id])
    if (missing) return { ok: false, error: `Add the expiry date for the ${missing.docType}.` }
    for (const document of pending) {
      try {
        await submitDocumentReview(document.id, {
          status: 'approved',
          ...(document.needsExpiry ? { expires_on: expiryDates[document.id] } : {}),
        })
      } catch (error) {
        await afterChange()
        return {
          ok: false,
          error: describeLoadError(error, `Unable to approve the ${document.docType}. Try again.`),
        }
      }
    }
    appendAuditLog({
      action: 'DRIVER_APPLICATION_APPROVED',
      targetEntity: `${target.ref} · ${target.applicant}`,
      payload: { documents: pending.map((document) => document.docType).join(', ') },
      severity: 'Info',
    })
    await afterChange()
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
  ): Promise<UserActionResult> {
    const target = application.value
    const trimmed = reason.trim()
    if (!target) return { ok: false, error: 'This application is no longer available.' }
    if (!trimmed) return { ok: false, error: 'Add a reason for the rejection.' }
    try {
      await submitDocumentReview(document.id, { status: 'rejected', reason: trimmed })
    } catch (error) {
      return {
        ok: false,
        error: describeLoadError(error, `Unable to reject the ${document.docType}. Try again.`),
      }
    }
    appendAuditLog({
      action: 'DRIVER_APPLICATION_REJECTED',
      targetEntity: `${target.ref} · ${target.applicant}`,
      payload: { docType: document.docType, reason: trimmed },
      severity: 'Warning',
    })
    await afterChange()
    return { ok: true, message: `${document.docType} rejected. ${target.applicant} was told why.` }
  }

  return {
    application,
    notFound,
    loaded: computed(() => resource.data.value !== null),
    loading: resource.loading,
    error: resource.error,
    refresh: resource.refresh,
    approveApplication,
    rejectDocument,
  }
}
