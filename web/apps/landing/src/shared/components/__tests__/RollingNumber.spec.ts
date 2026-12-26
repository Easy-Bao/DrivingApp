import { mount } from '@vue/test-utils'
import { describe, expect, it } from 'vitest'
import RollingNumber from '@/shared/components/RollingNumber.vue'

function turns(wrapper: ReturnType<typeof mount>) {
  return wrapper
    .findAll<HTMLElement>('.reel')
    .map((reel) => reel.element.style.transform.replace(/\s/g, ''))
}

describe('RollingNumber', () => {
  it('turns one wheel per digit to its number', () => {
    const wrapper = mount(RollingNumber, { props: { value: '₱61.05' } })

    expect(turns(wrapper)).toEqual([
      'translate(-50%,-60%)',
      'translate(-50%,-10%)',
      'translate(-50%,0%)',
      'translate(-50%,-50%)',
    ])
  })

  it('keeps the ones wheel when the number grows a digit', async () => {
    const wrapper = mount(RollingNumber, { props: { value: '₱61' } })
    const ones = wrapper.findAll('.reel').pop()?.element

    await wrapper.setProps({ value: '₱122' })
    expect(wrapper.findAll('.reel')).toHaveLength(3)
    expect(wrapper.findAll('.reel').pop()?.element).toBe(ones)
    expect(turns(wrapper).pop()).toBe('translate(-50%,-20%)')
  })

  it('waits at zero until it is seen', () => {
    const wrapper = mount(RollingNumber, { props: { value: '₱25', rollsIn: true } })
    expect(turns(wrapper)).toEqual(['translate(-50%,0%)', 'translate(-50%,0%)'])
  })

  it('reads out only the real number', () => {
    const wrapper = mount(RollingNumber, { props: { value: '₱25', rollsIn: true } })
    expect(wrapper.find('.sr-only').text()).toBe('₱25')
    expect(wrapper.find('.wheels').attributes('aria-hidden')).toBe('true')
  })
})
