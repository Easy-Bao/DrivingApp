import { defineRouteModule, ROUTE_NAMES } from '@/shared/routing'

export const accountRoutes = defineRouteModule({
  id: 'account',
  redirects: {
    '/account': '/account/profile',
    '/profile': '/account/profile',
  },
  routes: [
    {
      path: '/auth/login',
      name: ROUTE_NAMES.login,
      component: () => import('@/features/account/pages/LoginPage.vue'),
      meta: { public: true, hideChrome: true },
    },
    {
      path: '/auth/forgot-password',
      name: 'forgot-password',
      component: () => import('@/features/account/pages/ForgotPasswordPage.vue'),
      meta: { public: true, hideChrome: true },
    },
    {
      path: '/account/profile',
      name: 'profile',
      component: () => import('@/features/account/pages/ProfilePage.vue'),
      meta: { breadcrumb: { section: 'Account', sectionTo: '/account/profile', item: 'Profile' } },
    },
  ],
})
