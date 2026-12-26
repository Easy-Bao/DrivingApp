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

  it('links each page once and marks the current one', async () => {
    const { wrapper } = await renderHeader('/drive')
    const links = wrapper.findAll('a')

    expect(links.map((link) => link.attributes('href'))).toEqual([
      '/',
      '/',
      '/drive',
      '/help',
      '/download',
    ])
    const current = wrapper.findAll('nav [aria-current="page"]')
    expect(current).toHaveLength(1)
    expect(current[0]?.attributes('href')).toBe('/drive')
  })

  it('marks no page on the legal pages', async () => {
    const { wrapper } = await renderHeader('/terms')
    expect(wrapper.find('nav [aria-current="page"]').exists()).toBe(false)
  })

  it('opens the menu and closes it with Escape, returning focus', async () => {
    const { wrapper } = await renderHeader()
    const button = wrapper.find('button')

    expect(button.attributes('aria-expanded')).toBe('false')
    await button.trigger('click')
    expect(button.attributes('aria-expanded')).toBe('true')
    expect(wrapper.find('#site-menu').text()).toContain('Download App')

    window.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }))
    await flushPromises()
    expect(button.attributes('aria-expanded')).toBe('false')
    expect(document.activeElement).toBe(button.element)
  })

  it('closes the menu after choosing a page', async () => {
    const { router, wrapper } = await renderHeader()
    await wrapper.find('button').trigger('click')
    await wrapper.find('#site-menu a[href="/help"]').trigger('click')
    await flushPromises()

    expect(router.currentRoute.value.path).toBe('/help')
    expect(wrapper.find('button').attributes('aria-expanded')).toBe('false')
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
