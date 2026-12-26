import { mount } from '@vue/test-utils'
import { afterEach, describe, expect, it, vi } from 'vitest'
import { createMemoryHistory, createRouter } from 'vue-router'

async function openHelp(path = '/help') {
  const page = (await import('@/pages/help.vue')).default
  const blank = { template: '<div />' }
  const router = createRouter({
    history: createMemoryHistory(),
    routes: ['/', '/drive', '/download', '/architecture', '/help', '/terms', '/privacy'].map(
      (route) => ({ path: route, component: blank }),
    ),
  })
  await router.push(path)
  return mount(page, { global: { plugins: [router] }, attachTo: document.body })
}

describe('Help page', () => {
  afterEach(() => {
    vi.unstubAllEnvs()
    vi.resetModules()
    document.body.innerHTML = ''
  })

  it('opens on passenger answers and switches to driver answers', async () => {
    const page = await openHelp()
    expect(page.find('#passengers').attributes('aria-selected')).toBe('true')
    expect(page.find('#help-answers').text()).toContain('How do I book a ride?')
    expect(page.find('#help-answers').text()).not.toContain('How do I get paid?')

    await page.find('#drivers').trigger('click')
    expect(page.find('#drivers').attributes('aria-selected')).toBe('true')
    expect(page.find('#help-answers').text()).toContain('How do I get paid?')
    expect(page.find('#help-answers').text()).not.toContain('How do I book a ride?')
  })

  it('opens on driver answers from the driver app link', async () => {
    const page = await openHelp('/help#drivers')
    expect(page.find('#drivers').attributes('aria-selected')).toBe('true')
    expect(page.find('#help-answers').text()).toContain('How do I top up credits?')
  })

  it('moves between the tabs with the arrow keys', async () => {
    const page = await openHelp()
    await page.find('#passengers').trigger('keydown', { key: 'ArrowRight' })
    await vi.waitFor(() => expect(document.activeElement?.id).toBe('drivers'))
    expect(page.find('#drivers').attributes('aria-selected')).toBe('true')
  })

  it('searches passenger and driver answers together', async () => {
    const page = await openHelp()
    await page.find('input[type="search"]').setValue('cancel')

    expect(page.find('#help-answers').text()).toContain('For passengers')
    expect(page.find('#help-answers').text()).toContain('What happens if I cancel a ride?')
    expect(page.find('[role="status"]').text()).toMatch(/^\d+ answers$/)
  })

  it('opens the answer when only one matches', async () => {
    const page = await openHelp()
    await page.find('input[type="search"]').setValue('Lost wallet')

    expect(page.find('[role="status"]').text()).toBe('1 answer')
    expect(page.find('details').attributes('open')).toBeDefined()
    expect(page.find('details').text()).toContain('Report a lost item')
  })

  it('says so when nothing matches', async () => {
    const page = await openHelp()
    await page.find('input[type="search"]').setValue('zzzz')

    expect(page.find('[role="status"]').text()).toBe('No answers found')
    expect(page.findAll('details')).toHaveLength(0)
  })

  it('offers the support address, or says it is missing', async () => {
    vi.stubEnv('VITE_SUPPORT_EMAIL', 'help@example.test')
    const page = await openHelp()
    expect(page.find('a[href="mailto:help@example.test"]').text()).toBe('Email Support')

    vi.resetModules()
    vi.stubEnv('VITE_SUPPORT_EMAIL', '')
    const withoutAddress = await openHelp()
    expect(withoutAddress.find('a[href^="mailto:"]').exists()).toBe(false)
    expect(withoutAddress.text()).toContain('Support contact is not available yet.')
  })
})
