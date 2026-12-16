import { defineRouteModule } from '@/shared/routing'

export const paymentsRoutes = defineRouteModule({
  id: 'payments',
  redirects: {
    '/payments': '/payments/settlements',
    '/payment': '/payments/settlements',
    '/payments/topups': '/payments/settlements',
    '/payments/refunds': '/payments/settlements',
  },
  routes: [
    {
      path: '/payments/settlements',
      name: 'settlements',
      component: () => import('@/features/payments/pages/SettlementsPage.vue'),
      meta: {
        nav: {
          placement: 'payments',
          label: 'Settlements',
          icon: 'lucide:coins',
          keywords: ['cash', 'unpaid', 'reconcile', 'waive'],
        },
      },
    },
    {
      path: '/payments/transactions',
      name: 'transactions',
      component: () => import('@/features/payments/pages/TransactionsPage.vue'),
      meta: {
        nav: {
          placement: 'payments',
          label: 'Wallet Ledger',
          icon: 'lucide:receipt',
          keywords: ['transactions', 'credits', 'commission'],
        },
      },
    },
    {
      path: '/payments/earnings',
      name: 'driver-earnings',
      component: () => import('@/features/payments/pages/DriverEarningsPage.vue'),
      meta: {
        nav: {
          placement: 'payments',
          label: 'Earnings',
          icon: 'lucide:banknote',
          keywords: ['take-home', 'gross', 'payout'],
        },
      },
    },
    {
      path: '/payments/wallet',
      name: 'wallet',
      component: () => import('@/features/payments/pages/WalletPage.vue'),
      meta: {
        nav: {
          placement: 'payments',
          label: 'Wallets',
          icon: 'lucide:wallet-cards',
          keywords: ['balances', 'credit'],
        },
      },
    },
    {
      path: '/payments/settlements/:id',
      name: 'settlement',
      component: () => import('@/features/payments/pages/SettlementPage.vue'),
      meta: { isDetail: true },
    },
  ],
})
