import { httpClient } from '@/core/http/http-client'

export interface AccountPayload {
  id: number
  name: string
  email: string
  phone: string
  role: string
  joined_at: string
}

export interface PasswordChangePayload {
  data?: { token?: string; refreshToken?: string }
}

export function fetchAccount(): Promise<AccountPayload> {
  return httpClient<AccountPayload>('/v1/admin/me')
}

export function renameAccount(name: string): Promise<AccountPayload> {
  return httpClient<AccountPayload>('/v1/admin/me', {
    method: 'PATCH',
    body: JSON.stringify({ name }),
  })
}

export function changeAccountPassword(
  currentPassword: string,
  newPassword: string,
): Promise<PasswordChangePayload> {
  return httpClient<PasswordChangePayload>('/v1/users/me/password', {
    method: 'PATCH',
    body: JSON.stringify({ current_password: currentPassword, new_password: newPassword }),
  })
}

export function requestPasswordResetCode(email: string): Promise<unknown> {
  return httpClient('/v1/auth/admin/forgot-password', {
    method: 'POST',
    body: JSON.stringify({ email }),
  })
}

export function resetForgottenPassword(
  email: string,
  code: string,
  newPassword: string,
): Promise<unknown> {
  return httpClient('/v1/auth/admin/reset-password', {
    method: 'POST',
    body: JSON.stringify({ email, code, newPassword }),
  })
}
