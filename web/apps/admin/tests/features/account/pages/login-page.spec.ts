import { reactive } from 'vue'
import { beforeEach, describe, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import LoginPage from '@/features/account/pages/LoginPage.vue'
import { getAuthSession, isSessionAuthenticated, lockAuthSession } from '@/core/auth/auth-session'
import { installFakeAuthServer } from '../../../support/fake-auth-server'

const mockReplace = vi.fn()
const mockRoute = reactive({
  query: {} as Record<string, string>,
})

vi.mock('vue-router', () => ({
  useRoute: () => mockRoute,
  useRouter: () => ({ replace: mockReplace, push: mockReplace }),
}))

describe('LoginPage', () => {
  beforeEach(() => {
    mockReplace.mockClear()
    mockRoute.query = {}
    lockAuthSession()
  })

  it('validates email and password fields individually before submitting', async () => {
    const fetchSpy = vi.fn()
    vi.stubGlobal('fetch', fetchSpy)
    const wrapper = mount(LoginPage)

    await wrapper.find('form').trigger('submit')
    expect(wrapper.find('#operator-email-error').text()).toBe('Enter your email address.')
    expect(wrapper.find('#operator-password-error').text()).toBe('Enter your password.')
    expect(fetchSpy).not.toHaveBeenCalled()

    await wrapper.find('#operator-email').setValue('not-an-email')
    expect(wrapper.find('#operator-email-error').text()).toBe('Enter a valid email address.')

    await wrapper.find('#operator-email').setValue('ops@example.test')
    expect(wrapper.find('#operator-email-error').exists()).toBe(false)

    await wrapper.find('#operator-password').setValue('secret-8')
    expect(wrapper.find('#operator-password-error').exists()).toBe(false)
  })

  it('shows the server answer for a wrong password and blocks unsafe redirects', async () => {
    installFakeAuthServer({ loginStatus: 401 })
    const wrapper = mount(LoginPage)

    expect(wrapper.text()).toContain('RideCo')
    await wrapper.find('#operator-email').setValue('ops@example.test')
    await wrapper.find('#operator-password').setValue('wrong')
    await wrapper.find('form').trigger('submit')
    await flushPromises()

    expect(wrapper.text()).toContain('Email or password is incorrect.')
    expect(isSessionAuthenticated()).toBe(false)
    expect(mockReplace).not.toHaveBeenCalled()

    await wrapper.find('#operator-password').setValue('wron')
    expect(wrapper.text()).not.toContain('Email or password is incorrect.')

    installFakeAuthServer()
    mockRoute.query = { redirect: 'https://evil.example/phish' }
    await wrapper.find('#operator-password').setValue('secret-8')
    await wrapper.find('form').trigger('submit')
    await flushPromises()

    expect(isSessionAuthenticated()).toBe(true)
    expect(getAuthSession().operatorEmail).toBe('ops@example.test')
    expect(mockReplace).toHaveBeenCalledWith('/dashboard/overview')
  })

  it('redirects to validated internal routes after sign in', async () => {
    installFakeAuthServer()
    mockRoute.query = { redirect: '/payments/topups?tab=pending' }
    const wrapper = mount(LoginPage)

    await wrapper.find('#operator-email').setValue('ops@example.test')
    await wrapper.find('#operator-password').setValue('secret-8')
    await wrapper.find('form').trigger('submit')
    await flushPromises()

    expect(mockReplace).toHaveBeenCalledWith('/payments/topups?tab=pending')
  })
})
