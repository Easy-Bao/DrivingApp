import { mount } from '@vue/test-utils'
import { afterEach, describe, expect, it, vi } from 'vitest'
import { createMemoryHistory, createRouter } from 'vue-router'
import DownloadPage from '@/pages/download.vue'
import DrivePage from '@/pages/drive.vue'

function createPagesRouter() {
  return createRouter({
    history: createMemoryHistory(),
    routes: [
      { path: '/', component: { template: '<div>Home</div>' } },
      { path: '/drive', component: DrivePage },
      { path: '/download', component: DownloadPage },
      { path: '/architecture', component: { template: '<div>Architecture</div>' } },
    ],
  })
}

describe('Drive and Download pages', () => {
  afterEach(() => vi.unstubAllEnvs())

  it('renders drive page with earnings estimate', async () => {
    const router = createPagesRouter()
    await router.push('/drive')
    await router.isReady()

    const wrapper = mount(DrivePage, {
      global: { plugins: [router] },
    })

    expect(wrapper.find('h1').text()).toBe('Drive EasyRide')
    expect(wrapper.text()).toContain('Earnings Estimate')
  })

  it('displays compact route handoff summary on /download when query params are present', async () => {
    const router = createPagesRouter()
    await router.push('/download?from=Agora+Market&to=Dao+Capitol&tier=comfort&fare=69')
    await router.isReady()

    const wrapper = mount(DownloadPage, {
      global: { plugins: [router] },
    })

    expect(wrapper.find('h1').text()).toBe('Get EasyRide')
    expect(wrapper.text()).toContain('Agora Market')
    expect(wrapper.text()).toContain('Dao Capitol')
    expect(wrapper.text()).toContain('Uphill')
    expect(wrapper.text()).toContain('₱69')
    expect(wrapper.text()).toContain('Google Play')
    expect(wrapper.text()).toContain('App Store')
  })

  it('opens each configured download at its own HTTPS destination', async () => {
    vi.stubEnv('VITE_PASSENGER_PLAY_URL', 'https://play.example.com/passenger')
    vi.stubEnv('VITE_PASSENGER_IOS_URL', 'https://store.example.com/passenger')
    vi.stubEnv('VITE_DRIVER_PLAY_URL', 'https://play.example.com/driver')
    vi.stubEnv('VITE_DRIVER_APK_URL', 'https://release.example.com/driver.apk')
    const router = createPagesRouter()
    await router.push('/download')
    const wrapper = mount(DownloadPage, { global: { plugins: [router] } })

    const links = wrapper.findAll('article a')
    expect(links.map((link) => link.attributes('href'))).toEqual([
      'https://play.example.com/passenger',
      'https://store.example.com/passenger',
      'https://play.example.com/driver',
      'https://release.example.com/driver.apk',
    ])
    for (const link of links) {
      expect(link.attributes('target')).toBe('_blank')
      expect(link.attributes('rel')).toBe('noopener noreferrer')
    }
  })

  it('disables unavailable stores and does not link back to the download page', async () => {
    vi.stubEnv('VITE_PASSENGER_PLAY_URL', '')
    vi.stubEnv('VITE_PASSENGER_IOS_URL', 'javascript:void(0)')
    vi.stubEnv('VITE_DRIVER_PLAY_URL', `${window.location.origin}/download#android`)
    vi.stubEnv('VITE_DRIVER_APK_URL', '/download#apk')
    const router = createPagesRouter()
    await router.push('/download')
    const wrapper = mount(DownloadPage, { global: { plugins: [router] } })

    expect(wrapper.findAll('article a')).toHaveLength(0)
    const unavailable = wrapper.findAll('article button:disabled')
    expect(unavailable).toHaveLength(3)
    for (const button of unavailable) {
      expect(button.text()).toContain('Coming soon')
    }
  })

  it('updates the pressed role when only the route query changes', async () => {
    const router = createPagesRouter()
    await router.push('/download?role=driver')
    const wrapper = mount(DownloadPage, { global: { plugins: [router] } })
    const buttons = wrapper.findAll('[aria-label="Switch app edition"] button')
    expect(buttons.map((button) => button.attributes('aria-pressed'))).toEqual(['false', 'true'])

    await router.push('/download?role=passenger')
    expect(buttons.map((button) => button.attributes('aria-pressed'))).toEqual(['true', 'false'])
  })

  it('moves focus into mobile navigation and restores it on Escape', async () => {
    const router = createPagesRouter()
    await router.push('/download')
    const wrapper = mount(DownloadPage, { attachTo: document.body, global: { plugins: [router] } })
    try {
      const trigger = wrapper.get<HTMLButtonElement>('[aria-label="Toggle navigation menu"]')
      trigger.element.focus()
      await trigger.trigger('click')
      const firstLink = wrapper.get('[aria-label="Mobile navigation"] a')
      expect(document.activeElement).toBe(firstLink.element)
      expect(trigger.attributes('aria-expanded')).toBe('true')

      await firstLink.trigger('keydown', { key: 'Escape' })
      expect(document.activeElement).toBe(trigger.element)
      expect(trigger.attributes('aria-expanded')).toBe('false')
      expect(wrapper.find('[aria-label="Mobile navigation"]').exists()).toBe(false)
    } finally {
      wrapper.unmount()
    }
  })

  it('only shows footer links with configured HTTPS destinations', async () => {
    vi.stubEnv('VITE_TERMS_URL', 'https://legal.example.com/terms')
    vi.stubEnv('VITE_PRIVACY_URL', '')
    vi.stubEnv('VITE_SUPPORT_URL', 'https://help.example.com/contact')
    const router = createPagesRouter()
    await router.push('/download')
    const wrapper = mount(DownloadPage, { global: { plugins: [router] } })

    const links = wrapper.get('[aria-label="Help and legal"]').findAll('a')
    expect(links.map((link) => [link.text(), link.attributes('href')])).toEqual([
      ['Terms', 'https://legal.example.com/terms'],
      ['Support', 'https://help.example.com/contact'],
    ])
  })
})
