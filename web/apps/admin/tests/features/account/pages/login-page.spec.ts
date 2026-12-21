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

  it('shows the server answer for a wrong password and blocks unsafe redirects', async () => {
    installFakeAuthServer({ loginStatus: 401 })
    const wrapper = mount(LoginPage)

    expect(wrapper.text()).toContain('EasyRide Admin')
    expect(wrapper.find('a[href="/auth/forgot-password"]').text()).toBe('Forgot password?')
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
