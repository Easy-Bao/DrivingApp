import { mount } from '@vue/test-utils'
import { afterEach, describe, expect, it, vi } from 'vitest'
import type { Component } from 'vue'
import { createMemoryHistory, createRouter } from 'vue-router'

async function renderPage(load: () => Promise<{ default: Component }>) {
  const page = (await load()).default
  const blank = { template: '<div />' }
  const router = createRouter({
    history: createMemoryHistory(),
    routes: ['/', '/drive', '/download', '/architecture', '/help', '/terms', '/privacy'].map(
      (path) => ({ path, component: blank }),
    ),
  })
  await router.push('/')
  return mount(page, { global: { plugins: [router] } })
}

describe('Legal and help pages', () => {
  afterEach(() => {
    vi.unstubAllEnvs()
    vi.resetModules()
  })

  it('shows the dated terms and the support address', async () => {
    vi.stubEnv('VITE_SUPPORT_EMAIL', 'help@example.test')
    const page = await renderPage(() => import('@/pages/terms.vue'))

    expect(page.find('h1').text()).toBe('RideCo Terms of Service')
    expect(page.text()).toMatch(/Effective \w+ \d+, \d{4}/)
    expect(page.text()).toContain('Fares and cash payment')
    expect(page.find('a[href="mailto:help@example.test"]').exists()).toBe(true)
  })

  it('explains location and deletion in the privacy policy', async () => {
    const page = await renderPage(() => import('@/pages/privacy.vue'))

    expect(page.find('h1').text()).toBe('RideCo Privacy Policy')
    expect(page.text()).toContain('Location')
    expect(page.text()).toContain('When you delete your account')
  })

  it('keeps a separate driver section that the driver app can open', async () => {
    vi.stubEnv('VITE_SUPPORT_EMAIL', '')
    const page = await renderPage(() => import('@/pages/help.vue'))

    expect(page.find('#passengers').text()).toContain('How do I book a ride?')
    expect(page.find('#drivers').text()).toContain('How do I get paid?')
    expect(page.find('a[href^="mailto:"]').exists()).toBe(false)
    expect(page.text()).toContain('Support contact is not available yet.')
  })

  it('links the pages from the footer', async () => {
    const page = await renderPage(() => import('@/pages/terms.vue'))
    const links = page.findAll('footer a').map((link) => link.attributes('href'))

    expect(links).toEqual(expect.arrayContaining(['/help', '/terms', '/privacy']))
  })
})
