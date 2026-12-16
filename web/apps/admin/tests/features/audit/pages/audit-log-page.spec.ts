import { describe, expect, it } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import AuditLogsPage from '@/features/audit/pages/AuditLogPage.vue'
import { auditPayload, installFakeAuditServer } from '../../../support/fake-audit-server'
import { waitForSearch } from '../../../support/wait-for-search'

describe('admin/audit-logs page', () => {
  it('shows admin changes, switches to everyone and searches', async () => {
    const server = installFakeAuditServer([
      auditPayload(),
      auditPayload({ id: 8, action: 'operator.suspended', target_type: 'user', target_id: '12' }),
      auditPayload({
        id: 9,
        actor_id: 4,
        actor_name: 'Althea Villanueva',
        actor_role: 'passenger',
        action: 'ride.cancelled',
        target_type: 'ride',
        target_id: '41',
      }),
    ])
    const wrapper = mount(AuditLogsPage)
    await flushPromises()

    expect(server.views).toEqual(['admins'])
    expect(wrapper.text()).toContain('Resolved a settlement')
    expect(wrapper.text()).toContain('Suspended an operator')
    expect(wrapper.text()).not.toContain('Cancelled a trip')

    const everyone = wrapper.findAll('button').find((item) => item.text() === 'Everyone')
    await everyone!.trigger('click')
    await flushPromises()
    expect(server.views).toContain('all')
    expect(wrapper.text()).toContain('Cancelled a trip')
    expect(wrapper.text()).toContain('Rider')

    await wrapper.find('input[aria-label="Search the audit log"]').setValue('althea')
    await waitForSearch()
    expect(wrapper.text()).toContain('Trip #41')
    expect(wrapper.text()).not.toContain('Settlement STL-16')
    wrapper.unmount()
  })

  it('says when nothing has been recorded', async () => {
    installFakeAuditServer([])
    const wrapper = mount(AuditLogsPage)
    await flushPromises()
    expect(wrapper.text()).toContain('No changes recorded yet')
    wrapper.unmount()
  })
})
