import { defineRouteModule } from '@/shared/routing'

export const paymentsRoutes = defineRouteModule({
  id: 'payments',
  redirects: {
    '/payments': '/payments/top-ups',
    '/payment': '/payments/top-ups',
    '/payments/refunds': '/payments/top-ups',
    '/payments/settlements': '/payments/top-ups',
    '/payments/transactions': '/payments/top-up-history',
    '/payments/wallet': '/users/drivers',
  },
  routes: [
    {
      path: '/payments/earnings',
      name: 'driver-earnings',
      component: () => import('@/features/payments/pages/DriverEarningsPage.vue'),
      meta: {
        nav: {
          placement: 'payments',
          label: 'Driver Earnings',
          icon: 'lucide:banknote',
          keywords: ['fares', 'cash', 'take-home', 'gross'],
        },
      },
    },
  ],
})
