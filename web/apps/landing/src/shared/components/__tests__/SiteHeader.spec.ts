import { flushPromises, mount } from '@vue/test-utils'
import { afterEach, describe, expect, it } from 'vitest'
import { createMemoryHistory, createRouter } from 'vue-router'
import SiteHeader from '@/shared/components/SiteHeader.vue'

async function renderHeader(path = '/') {
  const router = createRouter({
    history: createMemoryHistory(),
    routes: ['/', '/drive', '/help', '/download', '/terms'].map((route) => ({
      path: route,
      component: { template: '<div />' },
    })),
  })
  await router.push(path)
  const wrapper = mount(SiteHeader, { attachTo: document.body, global: { plugins: [router] } })
  return { router, wrapper }
}

describe('SiteHeader', () => {
  afterEach(() => {
    document.body.innerHTML = ''
    window.scrollY = 0
  })

  it('links each page and marks the current one', async () => {
    const { wrapper } = await renderHeader('/help')
    const links = wrapper.findAll('a')

    expect(links.map((link) => link.attributes('href'))).toEqual(['/', '/', '/help', '/download'])
    const current = wrapper.findAll('nav [aria-current]')
    expect(current).toHaveLength(1)
    expect(current[0]?.attributes('href')).toBe('/help')
  })

  it('opens RideCo Drivers from the partner menu', async () => {
    const { router, wrapper } = await renderHeader()
    const partner = wrapper.find('[aria-controls="partner-menu"]')

    expect(partner.text()).toContain('Partner With Us')
    expect(partner.attributes('aria-expanded')).toBe('false')
    await partner.trigger('click')
    expect(partner.attributes('aria-expanded')).toBe('true')
    expect(wrapper.find('#partner-menu').text()).toContain('RideCo Drivers')

    await wrapper.find('#partner-menu a').trigger('click')
    await flushPromises()
    expect(router.currentRoute.value.path).toBe('/drive')
    expect(partner.attributes('aria-expanded')).toBe('false')
    expect(partner.attributes('aria-current')).toBe('true')
  })

  it('closes the partner menu with Escape or a click outside', async () => {
    const { wrapper } = await renderHeader()
    const partner = wrapper.find('[aria-controls="partner-menu"]')

    await partner.trigger('click')
    window.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }))
    await flushPromises()
    expect(partner.attributes('aria-expanded')).toBe('false')
    expect(document.activeElement).toBe(partner.element)

    await partner.trigger('click')
    document.body.dispatchEvent(new Event('pointerdown', { bubbles: true }))
    await flushPromises()
    expect(partner.attributes('aria-expanded')).toBe('false')
  })

  it('marks no page on the legal pages', async () => {
    const { wrapper } = await renderHeader('/terms')
    expect(wrapper.find('nav [aria-current]').exists()).toBe(false)
  })

  it('opens the menu and closes it with Escape, returning focus', async () => {
    const { wrapper } = await renderHeader()
    const button = wrapper.find('[aria-controls="site-menu"]')

    expect(button.attributes('aria-expanded')).toBe('false')
    await button.trigger('click')
    expect(button.attributes('aria-expanded')).toBe('true')
    expect(wrapper.find('#site-menu').text()).toContain('Download App')
    expect(wrapper.find('#site-menu a[href="/drive"]').text()).toContain('RideCo Drivers')

    window.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }))
    await flushPromises()
    expect(button.attributes('aria-expanded')).toBe('false')
    expect(document.activeElement).toBe(button.element)
  })

  it('closes the menu after choosing a page', async () => {
    const { router, wrapper } = await renderHeader()
    await wrapper.find('[aria-controls="site-menu"]').trigger('click')
    await wrapper.find('#site-menu a[href="/help"]').trigger('click')
    await flushPromises()

    expect(router.currentRoute.value.path).toBe('/help')
    expect(wrapper.find('[aria-controls="site-menu"]').attributes('aria-expanded')).toBe('false')
  })

  it('gains an edge once the page scrolls', async () => {
    const { wrapper } = await renderHeader()
    expect(wrapper.find('header').classes()).toContain('border-transparent')

    window.scrollY = 200
    window.dispatchEvent(new Event('scroll'))
    await flushPromises()
    expect(wrapper.find('header').classes()).toContain('border-neutral-200')
  })
})
