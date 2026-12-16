import { computed } from 'vue'
import { replaceSessionTokens, updateSessionOperator } from '@/core'
import {
  changeAccountPassword,
  fetchAccount,
  renameAccount,
} from '@/features/account/data/account-api'
import { describeLoadError, useSharedLiveResource } from '@/shared'

export const MIN_PASSWORD_LENGTH = 8
export const MAX_NAME_LENGTH = 100

export type AccountActionResult = { ok: true } | { ok: false; error: string }

export function validateNewPassword(
  currentPassword: string,
  newPassword: string,
  confirmPassword: string,
): string | null {
  if (!currentPassword) return 'Enter your current password.'
  if (newPassword.length < MIN_PASSWORD_LENGTH) {
    return `Use a password of at least ${MIN_PASSWORD_LENGTH} characters.`
  }
  if (new TextEncoder().encode(newPassword).length > 72) return 'Use a shorter password.'
  if (newPassword === currentPassword) {
    return 'Choose a password different from your current one.'
  }
  if (newPassword !== confirmPassword) return 'The new passwords do not match.'
  return null
}

export function useAccount() {
  const resource = useSharedLiveResource('account', fetchAccount, {
    fallbackError: 'Unable to load your account. Check your connection and try again.',
  })

  async function rename(rawName: string): Promise<AccountActionResult> {
    const name = rawName.trim().split(/\s+/).join(' ')
    if (!name) return { ok: false, error: 'Enter your name.' }
    if (name.length > MAX_NAME_LENGTH) {
      return { ok: false, error: 'Keep your name under 100 characters.' }
    }
    try {
      resource.data.value = await renameAccount(name)
    } catch (error) {
      return { ok: false, error: describeLoadError(error, 'Unable to save your name. Try again.') }
    }
    updateSessionOperator({ operatorName: resource.data.value.name })
    return { ok: true }
  }

  async function changePassword(
    currentPassword: string,
    newPassword: string,
    confirmPassword: string,
  ): Promise<AccountActionResult> {
    const invalid = validateNewPassword(currentPassword, newPassword, confirmPassword)
    if (invalid) return { ok: false, error: invalid }
    try {
      const payload = await changeAccountPassword(currentPassword, newPassword)
      replaceSessionTokens(payload.data?.token ?? '', payload.data?.refreshToken ?? '')
    } catch (error) {
      return {
        ok: false,
        error: describeLoadError(error, 'Unable to change your password. Try again.'),
      }
    }
    return { ok: true }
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
