import { beforeEach, describe, expect, it, vi } from 'vitest'
import { mount } from '@vue/test-utils'
import { reactive } from 'vue'
import ConsoleLayout from '@/app/layouts/ConsoleLayout.vue'

const mockRoute = reactive({
  path: '/dashboard/overview',
  params: {} as Record<string, string>,
})

vi.mock('vue-router', () => ({
  useRoute: () => mockRoute,
  useRouter: () => ({ push: vi.fn() }),
  RouterLink: true,
}))

describe('ConsoleLayout', () => {
  beforeEach(() => {
    mockRoute.path = '/dashboard/overview'
    mockRoute.params = {}
  })

  function mountLayout() {
    return mount(ConsoleLayout, {
      global: {
        stubs: {
          Sidebar: { template: '<aside />' },
          NotificationCenter: { template: '<div />' },
          Icon: { template: '<span />' },
        },
      },
      slots: {
        default: '<div>Page Content</div>',
      },
    })
  }

  it('renders single-level breadcrumb for pinned Overview and two-level breadcrumbs for collection and config pages', () => {
    const overviewWrapper = mountLayout()
    const overviewNav = overviewWrapper.find('nav[aria-label="Breadcrumb"]')
    expect(overviewNav.find('[aria-current="page"]').text()).toBe('Overview')

    mockRoute.path = '/payments/settlements'
    const wrapper = mountLayout()
    const nav = wrapper.find('nav[aria-label="Breadcrumb"]')

    expect(nav.exists()).toBe(true)
    expect(nav.text()).toContain('Finance')
    expect(nav.text()).toContain('Settlements')
    expect(nav.find('[aria-current="page"]').text()).toBe('Settlements')

    mockRoute.path = '/config/fare-pricing'
    const configWrapper = mountLayout()
    const configNav = configWrapper.find('nav[aria-label="Breadcrumb"]')
    expect(configNav.text()).toContain('Pricing & Billing')
    expect(configNav.find('[aria-current="page"]').text()).toBe('Fare Configuration')
  })

  it('nests detail record breadcrumbs under their clickable parent collection', () => {
    mockRoute.path = '/payments/settlements/16'
    mockRoute.params = { id: '16' }
    const wrapper = mountLayout()
    const nav = wrapper.find('nav[aria-label="Breadcrumb"]')

    const links = nav
      .findAll('a')
      .map((anchor) => ({ text: anchor.text().trim(), href: anchor.attributes('href') }))
    expect(links).toContainEqual({ text: 'Finance', href: '/payments/settlements' })
    expect(links).toContainEqual({ text: 'Settlements', href: '/payments/settlements' })
    expect(nav.find('[aria-current="page"]').text()).toBe('#16')
  })

  it('nests settlement and driver application detail routes consistently', () => {
    mockRoute.path = '/users/driver-applications/APP-901'
    mockRoute.params = { id: 'APP-901' }
    const wrapper = mountLayout()
    const nav = wrapper.find('nav[aria-label="Breadcrumb"]')

    const links = nav
      .findAll('a')
      .map((anchor) => ({ text: anchor.text().trim(), href: anchor.attributes('href') }))
    expect(links).toContainEqual({ text: 'Users & Fleet', href: '/users/drivers' })
    expect(links).toContainEqual({
      text: 'Driver Applications',
      href: '/users/driver-applications',
    })
    expect(nav.find('[aria-current="page"]').text()).toBe('#APP-901')
  })

  it('exposes a skip-to-main-content link targeting the main landmark', () => {
    const wrapper = mountLayout()
    const skipLink = wrapper.find('a[href="#main-content"]')
    const main = wrapper.find('main#main-content')

    expect(skipLink.exists()).toBe(true)
    expect(skipLink.text().trim()).toBe('Skip to main content')
    expect(main.exists()).toBe(true)
    expect(main.attributes('tabindex')).toBe('-1')
  })
})
