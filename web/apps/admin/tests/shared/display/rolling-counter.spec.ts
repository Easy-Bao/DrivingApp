import { describe, expect, it } from 'vitest'
import { mount } from '@vue/test-utils'
import { motion } from 'motion-v'
import RollingCounter from '@/shared/display/RollingCounter.vue'

describe('RollingCounter', () => {
  it('renders accessible formatted text and animates each numeric digit reel to its target offset', async () => {
    const wrapper = mount(RollingCounter, {
      props: { value: '₱1,284.50' },
    })

    expect(wrapper.find('.sr-only').text()).toBe('₱1,284.50')

    const digits = wrapper.findAllComponents(motion.span)
    expect(digits).toHaveLength(6)
    expect(digits.map((digit) => digit.props('animate'))).toEqual([
      { y: '-10%' },
      { y: '-20%' },
      { y: '-80%' },
      { y: '-40%' },
      { y: '-50%' },
      { y: '0%' },
    ])

    await wrapper.setProps({ value: '₱9,042.75' })
    expect(wrapper.find('.sr-only').text()).toBe('₱9,042.75')

    const updatedDigits = wrapper.findAllComponents(motion.span)
    expect(updatedDigits.map((digit) => digit.props('animate'))).toEqual([
      { y: '-90%' },
      { y: '0%' },
      { y: '-40%' },
      { y: '-20%' },
      { y: '-70%' },
      { y: '-50%' },
    ])
  })

  it('renders non-numeric placeholders without digit reels', () => {
    const wrapper = mount(RollingCounter, {
      props: { value: '—' },
    })

    expect(wrapper.find('.sr-only').text()).toBe('—')
    expect(wrapper.findAllComponents(motion.span)).toHaveLength(0)
  })
})
