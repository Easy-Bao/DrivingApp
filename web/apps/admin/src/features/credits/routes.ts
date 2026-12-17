import { defineRouteModule } from '@/shared/routing'

export const creditsRoutes = defineRouteModule({
  id: 'credits',
  redirects: {
    '/payments/topups': '/payments/top-ups',
  },
  routes: [
    {
      path: '/payments/top-ups',
      name: 'credit-top-ups',
      component: () => import('@/features/credits/pages/TopUpsPage.vue'),
      meta: {
        nav: {
          placement: 'payments',
          label: 'Credit Top-ups',
          icon: 'lucide:badge-plus',
          keywords: ['credits', 'bank', 'qr', 'proof', 'approve', 'driver balance'],
        },
      },
    },
    {
      path: '/payments/top-up-history',
      name: 'credit-top-up-history',
      component: () => import('@/features/credits/pages/TopUpHistoryPage.vue'),
      meta: {
        nav: {
          placement: 'payments',
          label: 'Top-up History',
          icon: 'lucide:history',
          keywords: [
            'credits',
            'top-up',
            'history',
            'approved',
            'rejected',
            'receipt',
            'driver balance',
          ],
        },
      },
    },
    {
      path: '/config/top-up-payment',
      name: 'top-up-payment',
      component: () => import('@/features/credits/pages/TopUpPaymentPage.vue'),
      meta: {
        nav: {
          placement: 'pricing-config',
          label: 'Top-up Payment',
          icon: 'lucide:qr-code',
          keywords: ['bank', 'qr code', 'account number', 'credits'],
        },
      },
    },
  ],
})
