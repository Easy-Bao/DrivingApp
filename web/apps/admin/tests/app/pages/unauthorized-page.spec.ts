import { reactive } from 'vue'
import { beforeEach, describe, expect, it, vi } from 'vitest'
import { mount } from '@vue/test-utils'
import UnauthorizedPage from '@/app/pages/UnauthorizedPage.vue'
import { isSessionAuthenticated, startSessionForTesting } from '@/core/auth/auth-session'
import { ROUTE_NAMES } from '@/shared/routing'

const mockPush = vi.fn()
const mockRoute = reactive({
  query: {
    from: '/admin/operators',
  } as Record<string, string>,
})

vi.mock('vue-router', () => ({
  useRoute: () => mockRoute,
  useRouter: () => ({ push: mockPush }),
  RouterLink: true,
}))

describe('UnauthorizedPage', () => {
  beforeEach(() => {
    mockPush.mockClear()
    mockRoute.query = { from: '/admin/operators' }
    startSessionForTesting()
  })

  it('explains the block and signs out to use another account', async () => {
    const wrapper = mount(UnauthorizedPage)

    expect(wrapper.text()).toContain('Restricted Access')
    expect(wrapper.text()).toContain('does not have admin access')
    expect(wrapper.text()).toContain('/admin/operators')

    const switchBtn = wrapper
      .findAll('button')
      .find((b) => b.text().includes('Use Another Account'))
    expect(switchBtn).toBeDefined()
    await switchBtn!.trigger('click')

    expect(isSessionAuthenticated()).toBe(false)
    expect(mockPush).toHaveBeenCalledWith({
      name: ROUTE_NAMES.login,
      query: { redirect: '/admin/operators' },
    })
  })
})
