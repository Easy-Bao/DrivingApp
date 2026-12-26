import { mount } from '@vue/test-utils'
import { describe, expect, it } from 'vitest'
import { createMemoryHistory, createRouter } from 'vue-router'
import applicationRouter from '@/app/router/application-router'
import NotFoundPage from '@/pages/[...path].vue'

describe('Not found page', () => {
  it('says the page is missing and offers a way out', async () => {
    const router = createRouter({
      history: createMemoryHistory(),
      routes: [{ path: '/:path(.*)*', component: { template: '<div />' } }],
    })
    await router.push('/no-such-page')
    const page = mount(NotFoundPage, { global: { plugins: [router] } })
    const main = page.find('main')

    expect(main.find('h1').text()).toBe('This road is closed.')
    expect(main.text()).toContain('We can’t find that page.')
    expect(main.findAll('a').map((link) => link.attributes('href'))).toEqual(['/', '/help'])
    expect(main.findAll('img').map((picture) => picture.attributes('data-illustration'))).toEqual([
      'roadClosed',
    ])
  })

  it('names the browser tab after the missing page', async () => {
    await applicationRouter.push('/no-such-page')
    expect(document.title).toBe('RideCo — Page not found')

    await applicationRouter.push('/help')
    expect(document.title).toBe('RideCo — Help')
  })
})
