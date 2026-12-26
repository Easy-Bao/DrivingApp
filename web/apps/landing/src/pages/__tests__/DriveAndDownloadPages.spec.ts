import { mount } from '@vue/test-utils'
import { describe, expect, it } from 'vitest'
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
      ...['/architecture', '/help', '/terms', '/privacy'].map((path) => ({
        path,
        component: { template: '<div />' },
      })),
    ],
  })
}

describe('Drive and Download pages', () => {
  async function openDrivePage() {
    const router = createPagesRouter()
    await router.push('/drive')
    await router.isReady()
    return mount(DrivePage, { global: { plugins: [router] } }).find('main')
  }

  it('explains the driver offer and links to the driver app', async () => {
    const page = await openDrivePage()

    expect(page.find('h1').text()).toBe('Be a RideCo driver.')
    expect(page.findAll('h2').map((heading) => heading.text())).toEqual([
      'Why drive with us',
      'Drive what you have',
      'Earnings Estimate',
      'One app for your whole day',
      'What you need',
      'How to start',
      'Questions from drivers',
      'Ready to drive?',
    ])
    expect(page.findAll('a[href="/download?role=driver"]')).toHaveLength(2)
    expect(page.find('a[href="/help#drivers"]').exists()).toBe(true)
  })

  it('asks for the same four photos as the driver app', async () => {
    const page = await openDrivePage()
    const photos = page.findAll('#requirements h3').map((heading) => heading.text())

    expect(photos).toEqual(['Driver’s license', 'Vehicle papers', 'Vehicle photo', 'Face photo'])
  })

  it('displays compact route handoff summary on /download when query params are present', async () => {
    const router = createPagesRouter()
    await router.push('/download?from=Agora+Market&to=Dao+Capitol&tier=comfort&fare=69')
    await router.isReady()

    const wrapper = mount(DownloadPage, {
      global: { plugins: [router] },
    })

    expect(wrapper.find('h1').text()).toBe('Get RideCo')
    expect(wrapper.text()).toContain('Agora Market')
    expect(wrapper.text()).toContain('Dao Capitol')
    expect(wrapper.text()).toContain('Uphill')
    expect(wrapper.text()).toContain('₱69')
    expect(wrapper.text()).toContain('Google Play')
    expect(wrapper.text()).toContain('App Store')
    expect(wrapper.text()).toContain('RideCo Passenger')
  })
})
