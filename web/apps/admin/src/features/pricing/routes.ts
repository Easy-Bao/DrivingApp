import { defineRouteModule } from '@/shared/routing'

export const pricingRoutes = defineRouteModule({
  id: 'pricing',
  redirects: {
    '/config': '/config/fare-pricing',
    '/payments/fare-pricing': '/config/fare-pricing',
    '/payments/commission-settings': '/config/fare-pricing',
    '/config/commissions': '/config/fare-pricing',
    '/config/wallet-rules': '/config/fare-pricing',
    '/config/payment-channels': '/config/fare-pricing',
    '/config/dispatch-policy': '/config/fare-pricing',
    '/config/service-zones': '/config/fare-pricing',
    '/config/cities': '/config/fare-pricing',
    '/config/vehicle-classes': '/config/fare-pricing',
    '/config/document-rules': '/config/fare-pricing',
    '/config/safety-sos': '/config/fare-pricing',
    '/config/help-center': '/config/fare-pricing',
    '/config/legal-policies': '/config/fare-pricing',
    '/config/app-system': '/config/fare-pricing',
    '/settings': '/config/fare-pricing',
  },
  routes: [
    {
      path: '/config/fare-pricing',
      name: 'fare-pricing',
      component: () => import('@/features/pricing/pages/FarePricingPage.vue'),
      meta: {
        nav: {
          placement: 'pricing-config',
          label: 'Fares & Commission',
          icon: 'lucide:receipt-text',
          keywords: [
            'tariff',
            'rates',
            'base fare',
            'per km',
            'per minute',
            'airport',
            'discount',
            'senior',
            'pwd',
            'student',
            'commission',
            'platform fee',
            'bidding window',
            'timings',
          ],
        },
      },
    },
  ],
})
