import { createRouter, createWebHistory, type RouteRecordRaw } from 'vue-router'
import { routes, handleHotUpdate } from 'vue-router/auto-routes'
import { installRouterSecurityGuards } from '@/app/router/guards'

const SECTION_REDIRECTS: RouteRecordRaw[] = [
  { path: '/', redirect: '/dashboard/overview' },
  { path: '/dashboard', redirect: '/dashboard/overview' },
  { path: '/users', redirect: '/users/drivers' },
  { path: '/users/operators', redirect: '/admin/operators' },
  { path: '/users/roles', redirect: '/admin/operators' },
  { path: '/admin/roles', redirect: '/admin/operators' },
  { path: '/documents', redirect: '/documents/verification' },
  { path: '/trips', redirect: '/trips/all' },
  { path: '/payments', redirect: '/payments/settlements' },
  { path: '/payment', redirect: '/payments/settlements' },
  { path: '/payments/topups', redirect: '/payments/settlements' },
  { path: '/payments/refunds', redirect: '/payments/settlements' },
  { path: '/payments/fare-pricing', redirect: '/config/fare-pricing' },
  { path: '/payments/commission-settings', redirect: '/config/fare-pricing' },
  { path: '/reports', redirect: '/reports/trips' },
  { path: '/reports/export-center', redirect: '/reports/trips' },
  { path: '/support', redirect: '/support/ratings-reviews' },
  { path: '/support/tickets', redirect: '/support/ratings-reviews' },
  { path: '/support/lost-found', redirect: '/support/ratings-reviews' },
  { path: '/config', redirect: '/config/fare-pricing' },
  { path: '/config/commissions', redirect: '/config/fare-pricing' },
  { path: '/config/wallet-rules', redirect: '/config/fare-pricing' },
  { path: '/config/payment-channels', redirect: '/config/fare-pricing' },
  { path: '/config/dispatch-policy', redirect: '/config/fare-pricing' },
  { path: '/config/service-zones', redirect: '/config/fare-pricing' },
  { path: '/config/cities', redirect: '/config/fare-pricing' },
  { path: '/config/vehicle-classes', redirect: '/config/fare-pricing' },
  { path: '/config/document-rules', redirect: '/config/fare-pricing' },
  { path: '/config/safety-sos', redirect: '/config/fare-pricing' },
  { path: '/config/help-center', redirect: '/config/fare-pricing' },
  { path: '/config/legal-policies', redirect: '/config/fare-pricing' },
  { path: '/config/app-system', redirect: '/config/fare-pricing' },
  { path: '/settings', redirect: '/config/fare-pricing' },
  { path: '/settings/audit-logs', redirect: '/admin/audit-logs' },
  { path: '/admin', redirect: '/admin/operators' },
  { path: '/account', redirect: '/account/profile' },
  { path: '/profile', redirect: '/account/profile' },
]

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes: [...SECTION_REDIRECTS, ...routes],
  scrollBehavior() {
    return { top: 0 }
  },
})

if (import.meta.hot?.data) {
  handleHotUpdate(router)
}

installRouterSecurityGuards(router)

export default router
