import { defineRouteModule } from '@/shared/routing'

export const tripsRoutes = defineRouteModule({
  id: 'trips',
  redirects: {
    '/trips': '/trips/all',
  },
  routes: [
    {
      path: '/trips/all',
      name: 'all-trips',
      component: () => import('@/features/trips/pages/AllTripsPage.vue'),
      meta: {
        nav: {
          placement: 'trips',
          label: 'All Trips',
          icon: 'lucide:navigation',
          keywords: ['rides', 'bookings', 'history'],
        },
      },
    },
    {
      path: '/trips/bidding',
      name: 'bidding-sessions',
      component: () => import('@/features/trips/pages/BiddingSessionsPage.vue'),
      meta: {
        nav: {
          placement: 'trips',
          label: 'Live Bidding',
          icon: 'lucide:gavel',
          keywords: ['offers', 'bids', 'marketplace'],
        },
      },
    },
    {
      path: '/trips/dispatch',
      name: 'dispatch',
      component: () => import('@/features/trips/pages/DispatchPage.vue'),
      meta: {
        nav: {
          placement: 'trips',
          label: 'Dispatch',
          icon: 'lucide:radio',
          keywords: ['live', 'assign', 'surge', 'supply'],
        },
      },
    },
    {
      path: '/trips/cancellations-disputes',
      name: 'cancellations-disputes',
      component: () => import('@/features/trips/pages/CancellationsDisputesPage.vue'),
      meta: {
        nav: {
          placement: 'trips',
          label: 'Disputes',
          icon: 'lucide:alert-triangle',
          keywords: ['cancellations', 'fault', 'fee waiver'],
        },
      },
    },
    {
      path: '/trips/sos-alerts',
      name: 'sos-alerts',
      component: () => import('@/features/trips/pages/SosAlertsPage.vue'),
      meta: {
        nav: {
          placement: 'trips',
          label: 'SOS Alerts',
          icon: 'lucide:siren',
          keywords: ['emergency', '911', 'cdrrmo', 'panic'],
        },
      },
    },
    {
      path: '/trips/safety-reports',
      name: 'safety-reports',
      component: () => import('@/features/trips/pages/SafetyReportsPage.vue'),
      meta: {
        nav: {
          placement: 'trips',
          label: 'Safety Reports',
          icon: 'lucide:shield-alert',
          keywords: ['incidents', 'moderation', 'conduct'],
        },
      },
    },
  ],
})
