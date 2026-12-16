import { defineRouteModule, ROUTE_NAMES } from '@/shared/routing'

export const shellRoutes = defineRouteModule({
  id: 'shell',
  redirects: {
    '/': '/dashboard/overview',
  },
  routes: [
    {
      path: '/unauthorized',
      name: ROUTE_NAMES.unauthorized,
      component: () => import('@/app/pages/UnauthorizedPage.vue'),
      meta: {
        breadcrumb: {
          section: 'Security',
          sectionTo: '/dashboard/overview',
          item: 'Restricted Access',
        },
      },
    },
    {
      path: '/:path(.*)',
      name: ROUTE_NAMES.notFound,
      component: () => import('@/app/pages/NotFoundPage.vue'),
    },
  ],
})
