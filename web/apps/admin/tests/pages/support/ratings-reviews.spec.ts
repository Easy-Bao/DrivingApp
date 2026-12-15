import { beforeEach, describe, expect, it } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import { resetSettingsForTesting, useAuditLogs } from '@/features/settings'
import RatingsReviewsPage from '@/pages/support/ratings-reviews.vue'
import { installFakeReviewsServer, reviewPayload } from '../../support/fake-reviews-server'

function button(wrapper: ReturnType<typeof mount>, label: string) {
  return wrapper.findAll('button').find((item) => item.text() === label)
}

describe('support/ratings-reviews page', () => {
  beforeEach(() => {
    resetSettingsForTesting()
  })

  it('hides and restores a comment about a driver', async () => {
    const server = installFakeReviewsServer([
      reviewPayload(),
      reviewPayload({ kind: 'driver', id: 5, rating: 5, comment: 'Polite rider.' }),
    ])
    const wrapper = mount(RatingsReviewsPage, { attachTo: document.body })
    await flushPromises()
    const { logs } = useAuditLogs()

    expect(wrapper.text()).toContain('RVD-5')
    expect(wrapper.text()).toContain('RVR-5')
    expect(wrapper.text()).toContain('2 stars or less: 1')
    expect(wrapper.findAll('button').filter((item) => item.text() === 'Hide Comment')).toHaveLength(
      1,
    )

    await button(wrapper, 'Hide Comment')!.trigger('click')
    const reason = document.body.querySelector('textarea') as HTMLTextAreaElement
    reason.value = 'Insulting language.'
    reason.dispatchEvent(new Event('input'))
    await flushPromises()
    ;(
      Array.from(document.body.querySelectorAll('button')).find(
        (item) => item.textContent?.trim() === 'Hide Comment' && item.closest('[role="dialog"]'),
      ) as HTMLButtonElement
    ).click()
    await flushPromises()

    expect(server.requests.find((request) => request.method === 'POST')).toMatchObject({
      path: '/v1/admin/reviews/5/hide',
      body: { reason: 'Insulting language.' },
    })
    expect(wrapper.text()).toContain('Comment hidden.')
    expect(wrapper.text()).toContain('Insulting language.')
    expect(logs.value[0]?.action).toBe('REVIEW_COMMENT_HIDDEN')

    await button(wrapper, 'Restore')!.trigger('click')
    await flushPromises()
    ;(
      Array.from(document.body.querySelectorAll('[role="dialog"] button')).find(
        (item) => item.textContent?.trim() === 'Restore',
      ) as HTMLButtonElement
    ).click()
    await flushPromises()

    expect(server.reviews[0]!.hidden).toBe(false)
    expect(wrapper.text()).toContain('Comment restored.')
    wrapper.unmount()
  })

  it('filters to low ratings', async () => {
    installFakeReviewsServer([
      reviewPayload(),
      reviewPayload({ id: 6, rating: 5, comment: '', subject_name: 'Nora Santos' }),
    ])
    const wrapper = mount(RatingsReviewsPage)
    await flushPromises()

    await wrapper.find('button[aria-label="Filter reviews"]').trigger('click')
    await wrapper
      .findAll('[role="option"]')
      .find((option) => option.text() === '2 Stars or Less')!
      .trigger('click')
    expect(wrapper.text()).toContain('RVD-5')
    expect(wrapper.text()).not.toContain('Nora Santos')
  })

  it('explains an empty list', async () => {
    installFakeReviewsServer([])
    const empty = mount(RatingsReviewsPage)
    await flushPromises()
    expect(empty.text()).toContain('No reviews yet')
  })
})
