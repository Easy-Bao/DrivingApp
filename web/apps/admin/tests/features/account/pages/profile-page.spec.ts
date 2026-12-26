import { describe, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import ProfilePage from '@/features/account/pages/ProfilePage.vue'
import { getAuthSession, startSessionForTesting } from '@/core/auth/auth-session'
import { validateNewPassword } from '@/features/account'
import { ROUTE_NAMES } from '@/shared/routing'

const mockPush = vi.fn()

vi.mock('vue-router', () => ({
  useRouter: () => ({ push: mockPush }),
}))

function installFakeAccountServer() {
  const account = {
    id: 1,
    name: 'Admin Operator',
    email: 'admin@example.test',
    phone: '+639170000001',
    role: 'admin',
    joined_at: '2026-10-01T02:00:00Z',
  }
  const requests: { method: string; path: string; body: Record<string, string> }[] = []
  const json = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })
  vi.stubGlobal(
    'fetch',
    vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
      const path = new URL(String(input), 'http://localhost').pathname.replace(/^\/api/, '')
      const method = (init?.method ?? 'GET').toUpperCase()
      const body = init?.body ? (JSON.parse(String(init.body)) as Record<string, string>) : {}
      requests.push({ method, path, body })
      if (path === '/v1/admin/me' && method === 'GET') return json(account)
      if (path === '/v1/admin/me' && method === 'PATCH') {
        account.name = body.name ?? account.name
        return json(account)
      }
      if (path === '/v1/users/me/password' && method === 'PATCH') {
        if (body.current_password !== 'old-password') {
          return json({ message: 'Your current password is incorrect.' }, 422)
        }
        return json({ success: true, data: { token: 'next-access', refreshToken: 'next-refresh' } })
      }
      return json({ message: 'Offline in tests.' }, 503)
    }),
  )
  return { account, requests }
}

function typeInto(selector: string, value: string) {
  const input = document.body.querySelector(selector) as HTMLInputElement
  input.value = value
  input.dispatchEvent(new Event('input'))
}

describe('ProfilePage', () => {
  it('shows the signed-in account, saves a new name and changes the password', async () => {
    startSessionForTesting()
    const server = installFakeAccountServer()
    const wrapper = mount(ProfilePage, { attachTo: document.body })
    await flushPromises()

    expect(wrapper.text()).toContain('admin@example.test')
    expect(wrapper.text()).toContain('+639170000001')
    expect(wrapper.text()).toContain('Admin')
    const saveName = wrapper.findAll('button').find((item) => item.text() === 'Save Name')!
    expect(saveName.attributes('disabled')).toBeDefined()

    await wrapper.find('#profile-full-name').setValue('Ops Lead')
    await wrapper.find('form').trigger('submit')
    await flushPromises()
    expect(
      server.requests.some((item) => item.method === 'PATCH' && item.body.name === 'Ops Lead'),
    ).toBe(true)
    expect(getAuthSession().operatorName).toBe('Ops Lead')
    expect(wrapper.text()).toContain('Name saved.')

    await wrapper
      .findAll('button')
      .find((item) => item.text() === 'Change Password')!
      .trigger('click')
    await flushPromises()
    typeInto('#current-password', 'wrong-password')
    typeInto('#new-password', 'brand-new-pass')
    typeInto('#confirm-password', 'brand-new-pass')
    await flushPromises()
    ;(document.body.querySelector('#change-password-form') as HTMLFormElement).dispatchEvent(
      new Event('submit'),
    )
    await flushPromises()
    expect(document.body.textContent).toContain('Your current password is incorrect.')

    const toggleVisibilityBtn = Array.from(document.body.querySelectorAll('button')).find((btn) =>
      btn.textContent?.includes('Show passwords'),
    ) as HTMLButtonElement | undefined
    expect(toggleVisibilityBtn).toBeDefined()
    toggleVisibilityBtn!.click()
    await flushPromises()
    expect((document.body.querySelector('#new-password') as HTMLInputElement).type).toBe('text')

    typeInto('#current-password', 'old-password')
    await flushPromises()
    expect(document.body.textContent).not.toContain('Your current password is incorrect.')
    ;(document.body.querySelector('#change-password-form') as HTMLFormElement).dispatchEvent(
      new Event('submit'),
    )
    await flushPromises()
    expect(getAuthSession().refreshToken).toBe('next-refresh')
    expect(wrapper.text()).toContain('Password changed. Other devices were signed out.')
    wrapper.unmount()
  })

  it('locks the session through the router', async () => {
    startSessionForTesting()
    installFakeAccountServer()
    const wrapper = mount(ProfilePage)
    await flushPromises()
    await wrapper
      .findAll('button')
      .find((item) => item.text() === 'Lock Session')!
      .trigger('click')
    expect(mockPush).toHaveBeenCalledWith({
      name: ROUTE_NAMES.login,
      query: { redirect: '/account/profile' },
    })
  })

  it('shows inline per-field validation errors for name and password fields', async () => {
    startSessionForTesting()
    installFakeAccountServer()
    const wrapper = mount(ProfilePage, { attachTo: document.body })
    await flushPromises()

    await wrapper.find('#profile-full-name').setValue('   ')
    await wrapper.find('#profile-full-name').trigger('blur')
    expect(wrapper.find('#profile-full-name-error').text()).toBe('Enter your name.')
    expect(wrapper.find('#profile-full-name').attributes('aria-invalid')).toBe('true')

    await wrapper
      .findAll('button')
      .find((item) => item.text() === 'Change Password')!
      .trigger('click')
    await flushPromises()
    ;(document.body.querySelector('#change-password-form') as HTMLFormElement).dispatchEvent(
      new Event('submit'),
    )
    await flushPromises()
    expect(document.body.querySelector('#current-password-error')?.textContent).toContain(
      'Enter your current password.',
    )
    expect(document.body.querySelector('#new-password-error')?.textContent).toContain(
      'Enter a new password.',
    )
    expect(document.body.querySelector('#confirm-password-error')?.textContent).toContain(
      'Confirm your new password.',
    )
    wrapper.unmount()
  })

  it('checks new passwords before sending them', () => {
    expect(validateNewPassword('', 'abcdefgh', 'abcdefgh')).toBe('Enter your current password.')
    expect(validateNewPassword('old', 'short', 'short')).toContain('at least 8')
    expect(validateNewPassword('samesame', 'samesame', 'samesame')).toContain('different')
    expect(validateNewPassword('old-pass', 'abcdefgh', 'abcdefgx')).toBe(
      'The new passwords do not match.',
    )
    expect(validateNewPassword('old-pass', 'abcdefgh', 'abcdefgh')).toBeNull()
  })
})
