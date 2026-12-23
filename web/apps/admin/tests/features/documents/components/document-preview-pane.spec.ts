import { describe, expect, it } from 'vitest'
import { mount } from '@vue/test-utils'
import { DocumentPreviewPane } from '@/features/documents'

function mountPane(props: Record<string, unknown> = {}) {
  return mount(DocumentPreviewPane, {
    props: { url: 'blob:license', loading: false, error: null, alt: 'License', ...props },
  })
}

describe('documents/document preview pane', () => {
  it('zooms in steps, can be scrolled by keyboard while zoomed, and resets', async () => {
    const wrapper = mountPane()
    const zoomIn = wrapper.get('button[aria-label="Zoom in"]')
    expect(wrapper.find('[tabindex="0"]').exists()).toBe(false)

    await zoomIn.trigger('click')
    await zoomIn.trigger('click')
    expect(wrapper.text()).toContain('200%')
    expect(zoomIn.attributes('disabled')).toBeDefined()
    expect(wrapper.find('[tabindex="0"]').exists()).toBe(true)

    await wrapper
      .findAll('button')
      .find((button) => button.text() === 'Reset')!
      .trigger('click')
    expect(wrapper.text()).toContain('100%')
  })

  it('starts a new document unzoomed and upright', async () => {
    const wrapper = mountPane()
    await wrapper.get('button[aria-label="Zoom in"]').trigger('click')
    await wrapper.get('button[aria-label="Rotate right"]').trigger('click')
    expect(wrapper.get('img').attributes('style')).toContain('rotate(90deg)')

    await wrapper.setProps({ url: 'blob:face' })
    expect(wrapper.text()).toContain('100%')
    expect(wrapper.get('img').attributes('style')).toContain('rotate(0deg)')
  })

  it('shows a PDF without image controls but keeps the full size link', () => {
    const wrapper = mountPane({ contentType: 'application/pdf', title: 'Registration' })
    expect(wrapper.get('iframe').attributes('title')).toBe('Registration')
    expect(wrapper.find('button[aria-label="Zoom in"]').exists()).toBe(false)
    expect(wrapper.get('a[aria-label="Open full size"]').attributes('href')).toBe('blob:license')
  })

  it('offers a retry when the image is damaged', async () => {
    const wrapper = mountPane()
    await wrapper.get('img').trigger('error')
    expect(wrapper.get('[role="alert"]').text()).toBe('Unable to render this image preview.')
    await wrapper.get('button').trigger('click')
    expect(wrapper.emitted('retry')).toHaveLength(1)
  })
})
