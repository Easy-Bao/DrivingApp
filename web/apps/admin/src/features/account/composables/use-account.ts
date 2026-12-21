import { computed } from 'vue'
import { replaceSessionTokens, updateSessionOperator } from '@/core'
import {
  changeAccountPassword,
  fetchAccount,
  renameAccount,
  requestPasswordResetCode,
  resetForgottenPassword,
} from '@/features/account/data/account-api'
import { actionFailure, attemptAction, useSharedLiveResource, type ActionResult } from '@/shared'

export const MIN_PASSWORD_LENGTH = 8
export const MAX_NAME_LENGTH = 100
export const MAX_PASSWORD_BYTES = 72

export function normalizeAccountName(rawName: string): string {
  return rawName.trim().split(/\s+/).join(' ')
}

// The server counts bytes, not characters, for both limits.
function passwordLengthError(password: string): string | null {
  const bytes = new TextEncoder().encode(password).length
  if (bytes < MIN_PASSWORD_LENGTH) {
    return `Use a password of at least ${MIN_PASSWORD_LENGTH} characters.`
  }
  if (bytes > MAX_PASSWORD_BYTES) {
    return 'Use a shorter password.'
  }
  return null
}

export function validateNewPassword(
  currentPassword: string,
  newPassword: string,
  confirmPassword: string,
): string | null {
  if (!currentPassword) return 'Enter your current password.'
  const lengthError = passwordLengthError(newPassword)
  if (lengthError) return lengthError
  if (newPassword === currentPassword) {
    return 'Choose a password different from your current one.'
  }
  if (newPassword !== confirmPassword) return 'The new passwords do not match.'
  return null
}

function normalizeEmail(rawEmail: string): string {
  return rawEmail.trim().toLowerCase()
}

export function validatePasswordReset(
  code: string,
  newPassword: string,
  confirmPassword: string,
): string | null {
  if (!/^\d{6}$/.test(code.trim())) return 'Enter the 6-digit code from the email.'
  const lengthError = passwordLengthError(newPassword)
  if (lengthError) return lengthError
  if (newPassword !== confirmPassword) return 'The new passwords do not match.'
  return null
}

export async function sendPasswordResetCode(email: string): Promise<ActionResult> {
  const normalized = normalizeEmail(email)
  if (!normalized.includes('@')) return actionFailure('Enter your admin email address.')
  const result = await attemptAction(
    () => requestPasswordResetCode(normalized),
    'Unable to send a code. Check your connection and try again.',
  )
  return result.ok ? { ok: true } : result
}

export async function resetPassword(
  email: string,
  code: string,
  newPassword: string,
  confirmPassword: string,
): Promise<ActionResult> {
  const invalid = validatePasswordReset(code, newPassword, confirmPassword)
  if (invalid) return actionFailure(invalid)
  const result = await attemptAction(
    () => resetForgottenPassword(normalizeEmail(email), code.trim(), newPassword),
    'Unable to change your password. Check your connection and try again.',
  )
  return result.ok ? { ok: true } : result
}

export function useAccount() {
  const resource = useSharedLiveResource('account', fetchAccount, {
    fallbackError: 'Unable to load your account. Check your connection and try again.',
  })

  async function rename(rawName: string): Promise<ActionResult> {
    const name = normalizeAccountName(rawName)
    if (!name) return actionFailure('Enter your name.')
    if ([...name].length > MAX_NAME_LENGTH) {
      return actionFailure(`Use ${MAX_NAME_LENGTH} characters or fewer.`)
    }
    const attempt = await attemptAction(
      () => renameAccount(name),
      'Unable to save your name. Try again.',
    )
    if (!attempt.ok) return attempt
    resource.data.value = attempt.value
    updateSessionOperator({ operatorName: attempt.value.name })
    return attempt
  }

  async function changePassword(
    currentPassword: string,
    newPassword: string,
    confirmPassword: string,
  ): Promise<ActionResult> {
    const invalid = validateNewPassword(currentPassword, newPassword, confirmPassword)
    if (invalid) return actionFailure(invalid)
    const attempt = await attemptAction(
      () => changeAccountPassword(currentPassword, newPassword),
      'Unable to change your password. Try again.',
    )
    if (!attempt.ok) return attempt
    replaceSessionTokens(attempt.value.data?.token ?? '', attempt.value.data?.refreshToken ?? '')
    return attempt
  }

  return {
    account: computed(() => resource.data.value),
    loading: resource.loading,
    error: resource.error,
    refresh: resource.refresh,
    rename,
    changePassword,
  }
}
