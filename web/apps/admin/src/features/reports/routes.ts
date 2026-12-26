import { defineRouteModule } from '@/shared/routing'

export const reportsRoutes = defineRouteModule({
  id: 'reports',
  redirects: {
    '/reports': '/reports/trips',
    '/reports/export-center': '/reports/trips',
  },
  routes: [
    {
      path: '/reports/trips',
      name: 'trip-reports',
      component: () => import('@/features/reports/pages/TripReportPage.vue'),
      meta: {
        nav: {
          placement: 'reports',
          label: 'Trips',
          icon: 'lucide:chart-pie',
          keywords: ['analytics', 'volume'],
        },
      },
    },
    {
      path: '/reports/revenue',
      name: 'revenue-reports',
      component: () => import('@/features/reports/pages/RevenueReportPage.vue'),
      meta: {
        nav: {
          placement: 'reports',
          label: 'Revenue',
          icon: 'lucide:trending-up',
          keywords: ['income', 'commission', 'credits', 'top-up'],
        },
      },
    },
    {
      path: '/reports/driver-performance',
      name: 'driver-performance',
      component: () => import('@/features/reports/pages/DriverPerformanceReportPage.vue'),
      meta: {
        nav: {
          placement: 'reports',
          label: 'Performance',
          icon: 'lucide:award',
          keywords: ['drivers', 'acceptance', 'leaderboard'],
        },
      },
    },
    {
      path: '/reports/rider-activity',
      name: 'rider-activity',
      component: () => import('@/features/reports/pages/RiderActivityReportPage.vue'),
      meta: {
        nav: {
          placement: 'reports',
          label: 'Activity',
          icon: 'lucide:activity',
          keywords: ['cohorts', 'retention', 'passengers'],
        },
      },
    },
    {
      path: '/reports/cancellations',
      name: 'cancellation-report',
      component: () => import('@/features/reports/pages/CancellationReportPage.vue'),
      meta: {
        nav: {
          placement: 'reports',
          label: 'Cancellations',
          icon: 'lucide:chart-bar',
          keywords: ['abort', 'faults'],
        },
      },
    },
    {
      path: '/reports/peak-hours',
      name: 'peak-hours-demand',
      component: () => import('@/features/reports/pages/PeakHoursReportPage.vue'),
      meta: {
        nav: {
          placement: 'reports',
          label: 'Peak Demand',
          icon: 'lucide:flame',
          keywords: ['rush hour', 'heatmap', 'demand'],
        },
      },
    },
    {
      path: '/reports/document-expiry',
      name: 'document-expiry-report',
      component: () => import('@/features/reports/pages/DocumentExpiryReportPage.vue'),
      meta: {
        nav: {
          placement: 'reports',
          label: 'Expiry Forecast',
          icon: 'lucide:calendar-x',
          keywords: ['renewals', 'forecast', 'compliance'],
        },
      },
    },
  ],
})
