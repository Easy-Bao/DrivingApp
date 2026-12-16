import { defineRouteModule } from '@/shared/routing'

export const auditRoutes = defineRouteModule({
  id: 'audit',
  redirects: {
    '/settings/audit-logs': '/admin/audit-logs',
  },
  routes: [
    {
      path: '/admin/audit-logs',
      name: 'audit-logs',
      component: () => import('@/features/audit/pages/AuditLogPage.vue'),
      meta: {
        nav: {
          placement: 'governance',
          label: 'Audit Logs',
          icon: 'lucide:history',
          keywords: ['trail', 'events', 'history', 'changes'],
        },
      },
    },
  ],
})
