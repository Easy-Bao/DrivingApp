import { defineRouteModule } from '@/shared/routing'

export const usersRoutes = defineRouteModule({
  id: 'users',
  redirects: {
    '/users': '/users/drivers',
    '/users/operators': '/admin/operators',
    '/users/roles': '/admin/operators',
    '/admin': '/admin/operators',
    '/admin/roles': '/admin/operators',
  },
  routes: [
    {
      path: '/users/drivers',
      name: 'drivers',
      component: () => import('@/features/users/pages/DriversPage.vue'),
      meta: {
        nav: {
          placement: 'users',
          label: 'Drivers',
          icon: 'lucide:id-card',
          keywords: ['fleet', 'toda', 'bao-bao', 'suspend'],
        },
      },
    },
    {
      path: '/users/driver-applications',
      name: 'driver-applications',
      component: () => import('@/features/users/pages/DriverApplicationsPage.vue'),
      meta: {
        nav: {
          placement: 'users',
          label: 'Driver Applications',
          icon: 'lucide:user-plus',
          keywords: ['onboarding', 'kyc', 'applicants', 'review'],
        },
      },
    },
    {
      path: '/users/riders',
      name: 'riders',
      component: () => import('@/features/users/pages/RidersPage.vue'),
      meta: {
        nav: {
          placement: 'users',
          label: 'Riders',
          icon: 'lucide:user',
          keywords: ['passengers', 'customers', 'commuters'],
        },
      },
    },
    {
      path: '/admin/operators',
      name: 'operators',
      component: () => import('@/features/users/pages/OperatorsPage.vue'),
      meta: {
        nav: {
          placement: 'governance',
          label: 'Operators',
          icon: 'lucide:user-cog',
          keywords: ['staff', 'admins', 'suspend', 'access'],
        },
      },
    },
    {
      path: '/users/driver-applications/:id',
      name: 'driver-application',
      component: () => import('@/features/users/pages/DriverApplicationPage.vue'),
      meta: { isDetail: true },
    },
  ],
})
