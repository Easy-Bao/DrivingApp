import { defineRouteModule } from '@/shared/routing'

export const dashboardRoutes = defineRouteModule({
  id: 'dashboard',
  redirects: {
    '/dashboard': '/dashboard/overview',
  },
  routes: [
    {
      path: '/dashboard/overview',
      name: 'overview',
      component: () => import('@/features/dashboard/pages/OverviewPage.vue'),
      meta: {
        nav: {
          placement: 'pinned',
          label: 'Overview',
          icon: 'lucide:layout-dashboard',
          keywords: ['dashboard', 'home', 'kpi', 'metrics', 'summary', 'executive'],
        },
      },
    },
  ],
})
