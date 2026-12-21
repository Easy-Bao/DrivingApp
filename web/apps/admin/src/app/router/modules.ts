import type { RouteRecordRaw } from 'vue-router'
import { accountRoutes } from '@/features/account/routes'
import { announcementsRoutes } from '@/features/announcements/routes'
import { auditRoutes } from '@/features/audit/routes'
import { creditsRoutes } from '@/features/credits/routes'
import { dashboardRoutes } from '@/features/dashboard/routes'
import { documentsRoutes } from '@/features/documents/routes'
import { paymentsRoutes } from '@/features/payments/routes'
import { pricingRoutes } from '@/features/pricing/routes'
import { reportsRoutes } from '@/features/reports/routes'
import { supportRoutes } from '@/features/support/routes'
import { tripsRoutes } from '@/features/trips/routes'
import { usersRoutes } from '@/features/users/routes'
import { shellRoutes } from '@/app/router/shell-routes'
import type { RouteModule } from '@/shared/routing'

export const routeModules: readonly RouteModule[] = [
  dashboardRoutes,
  usersRoutes,
  documentsRoutes,
  tripsRoutes,
  paymentsRoutes,
  creditsRoutes,
  supportRoutes,
  announcementsRoutes,
  reportsRoutes,
  pricingRoutes,
  auditRoutes,
  accountRoutes,
  shellRoutes,
]

export const moduleRoutes: readonly RouteRecordRaw[] = routeModules.flatMap(
  (module) => module.routes,
)

export const moduleRedirects: readonly RouteRecordRaw[] = routeModules.flatMap((module) =>
  Object.entries(module.redirects ?? {}).map(([path, redirect]) => ({ path, redirect })),
)
