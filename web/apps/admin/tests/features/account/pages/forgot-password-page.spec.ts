import { describe, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import ForgotPasswordPage from '@/features/account/pages/ForgotPasswordPage.vue'
import { jsonResponse } from '../../../support/fake-auth-server'

function installFakeResetServer(resetAnswers: Response[]) {
  const requests: { path: string; body: unknown }[] = []
  vi.stubGlobal(
    'fetch',
    vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
      const path = new URL(String(input), window.location.origin).pathname.replace(/^\/api/, '')
      requests.push({ path, body: JSON.parse(String(init?.body ?? 'null')) })
      if (path === '/v1/auth/admin/forgot-password') {
        return jsonResponse({ success: true, data: { success: true } })
      }
      if (path === '/v1/auth/admin/reset-password') {
        return resetAnswers.shift() ?? jsonResponse({ message: 'unexpected' }, 500)
      }
      return jsonResponse({ message: 'not found' }, 404)
    }),
  )
  return requests
}

async function fillReset(
  wrapper: ReturnType<typeof mount>,
  code: string,
  password: string,
  confirm = password,
) {
  await wrapper.find('#reset-code').setValue(code)
  await wrapper.find('#reset-new-password').setValue(password)
  await wrapper.find('#reset-confirm-password').setValue(confirm)
  await wrapper.find('form').trigger('submit')
  await flushPromises()
}

describe('ForgotPasswordPage', () => {
  it('sends a code, checks the new password, and changes it', async () => {
    const requests = installFakeResetServer([
      jsonResponse({ message: 'That verification code is invalid or expired.' }, 400),
      jsonResponse({ success: true, message: 'password reset successful' }),
    ])
    const wrapper = mount(ForgotPasswordPage)

    await wrapper.find('#reset-email').setValue('not-an-email')
    await wrapper.find('form').trigger('submit')
    await flushPromises()
    expect(wrapper.text()).toContain('Enter your admin email address.')
    expect(requests).toHaveLength(0)

    await wrapper.find('#reset-email').setValue('  Ops@Example.test ')
    await wrapper.find('form').trigger('submit')
    await flushPromises()
    expect(requests).toEqual([
      { path: '/v1/auth/admin/forgot-password', body: { email: 'ops@example.test' } },
    ])
    expect(wrapper.text()).toContain('a 6-digit code is on its way')

    await fillReset(wrapper, '12345', 'new-password')
    expect(wrapper.text()).toContain('Enter the 6-digit code from the email.')
    await fillReset(wrapper, '123456', 'short')
    expect(wrapper.text()).toContain('Use a password of at least 8 characters.')
    // The server counts bytes: four two-byte letters meet its 8-byte minimum, so no length error here.
    await fillReset(wrapper, '123456', 'éøüñ', 'éøüñ-other')
    expect(wrapper.text()).toContain('The new passwords do not match.')
    await fillReset(wrapper, '123456', 'new-password', 'other-password')
    expect(wrapper.text()).toContain('The new passwords do not match.')
    expect(requests).toHaveLength(1)

    await fillReset(wrapper, '000000', 'new-password')
    expect(wrapper.find('[role="alert"]').text()).toBe(
      'That verification code is invalid or expired.',
    )

    await fillReset(wrapper, ' 654321 ', 'new-password')
    expect(requests[requests.length - 1]).toEqual({
      path: '/v1/auth/admin/reset-password',
      body: { email: 'ops@example.test', code: '654321', newPassword: 'new-password' },
    })
    expect(wrapper.text()).toContain('Your password was changed.')
    // Access tokens are revoked best effort, so the page must not promise every device is signed out.
    expect(wrapper.text()).not.toContain('signed out')
    expect(wrapper.find('a[href="/auth/login"]').text()).toBe('Sign in with your new password')
  })

  it('can send a new code or start over with another email', async () => {
    const requests = installFakeResetServer([])
    const wrapper = mount(ForgotPasswordPage)
    await wrapper.find('#reset-email').setValue('ops@example.test')
    await wrapper.find('form').trigger('submit')
    await flushPromises()

    const button = (label: string) => wrapper.findAll('button').find((b) => b.text() === label)!
    await button('Send a new code').trigger('click')
    await flushPromises()
    expect(requests.filter((r) => r.path === '/v1/auth/admin/forgot-password')).toHaveLength(2)

    await wrapper.find('#reset-new-password').setValue('chosen-for-ops')
    await wrapper.find('#reset-confirm-password').setValue('chosen-for-ops')
    await button('Use a different email').trigger('click')
    expect(wrapper.find('#reset-email').exists()).toBe(true)
    await wrapper.find('#reset-email').setValue('other@example.test')
    await wrapper.find('form').trigger('submit')
    await flushPromises()
    expect((wrapper.find('#reset-new-password').element as HTMLInputElement).value).toBe('')
    expect((wrapper.find('#reset-confirm-password').element as HTMLInputElement).value).toBe('')
    await button('Use a different email').trigger('click')
    expect(wrapper.find('#reset-code').exists()).toBe(false)
  })
})
